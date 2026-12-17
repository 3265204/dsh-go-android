part of './chat_list.dart';

typedef _VersionAnchor = ({int promptSeq, bool hasReply});

bool _isStreamingDraftItem(ChatItem item) => switch (item) {
  AssistantChatItem(:final seq, :final streaming) => seq == null && streaming,
  ToolChatItem(:final seq) => seq == null,
  _ => false,
};

/// Precomputed prompt/reply version anchors for one session, rebuilt only when
/// `turns` or the durable prefix of `items` changes (never on 32ms draft deltas).
class _VersionAnchors {
  const _VersionAnchors(this.byPrompt, this.byReply);

  final Map<int, _VersionAnchor> byPrompt;
  final Map<int, _VersionAnchor> byReply;

  factory _VersionAnchors.from(ChatState state) {
    final byPrompt = <int, _VersionAnchor>{};
    final byReply = <int, _VersionAnchor>{};
    final turns = state.turns;

    // Build sorted, merged closed [startSeq, endSeq] intervals of finished turns
    // once in O(T) (O(T log T) if out of order), then query each reply in O(log T).
    final finished = <(int, int)>[];
    var sorted = true;
    var prevStart = 0;
    for (final turn in turns) {
      final end = turn.endSeq;
      if (end == null || end < turn.startSeq) continue;
      if (finished.isNotEmpty && turn.startSeq < prevStart) sorted = false;
      prevStart = turn.startSeq;
      finished.add((turn.startSeq, end));
    }
    if (!sorted) {
      finished.sort((a, b) => a.$1.compareTo(b.$1));
    }
    final merged = <(int, int)>[];
    for (final span in finished) {
      if (merged.isEmpty || span.$1 > merged.last.$2) {
        merged.add(span);
      } else if (span.$2 > merged.last.$2) {
        merged[merged.length - 1] = (merged.last.$1, span.$2);
      }
    }

    bool inFinishedTurn(int seq) {
      var lo = 0;
      var hi = merged.length - 1;
      while (lo <= hi) {
        final mid = (lo + hi) >> 1;
        final span = merged[mid];
        if (seq < span.$1) {
          hi = mid - 1;
        } else if (seq > span.$2) {
          lo = mid + 1;
        } else {
          return true;
        }
      }
      return false;
    }

    int? prompt;
    int? reply;
    void flush() {
      final p = prompt;
      if (p == null) return;
      final r = reply;
      final anchor = (promptSeq: p, hasReply: r != null && inFinishedTurn(r));
      byPrompt.putIfAbsent(p, () => anchor);
      if (r != null) byReply[r] = anchor;
    }

    for (final item in state.items) {
      if (item is UserChatItem) {
        flush();
        prompt = item.seq;
        reply = null;
      } else if (item is AssistantChatItem &&
          !item.screenLine &&
          !item.streaming &&
          !item.interrupted &&
          item.text.trim().isNotEmpty) {
        reply = item.seq ?? reply;
      }
    }
    flush();
    return _VersionAnchors(byPrompt, byReply);
  }
}

final _versionAnchorsProvider = Provider.autoDispose.family<_VersionAnchors, String>((ref, sessionId) {
  ref.watch(
    chatProvider(sessionId).select((s) {
      final items = s.items;
      var durableCount = items.length;
      while (durableCount > 0 && _isStreamingDraftItem(items[durableCount - 1])) {
        durableCount--;
      }
      final lastDurable = durableCount > 0 ? items[durableCount - 1] : null;
      return (s.turns, durableCount, lastDurable);
    }),
  );
  return _VersionAnchors.from(ref.read(chatProvider(sessionId)));
});

/// Intercept only the focused question editor's original reveal request,
/// before the centered scroll view can misclassify it as already visible.
class _InlineEditorReveal extends SingleChildRenderObjectWidget {
  const _InlineEditorReveal({required this.onShow, required super.child});

  final bool Function(RenderObject, Rect?, Duration, Curve) onShow;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderInlineEditorReveal(onShow);

  @override
  void updateRenderObject(BuildContext context, _RenderInlineEditorReveal renderObject) {
    renderObject.onShow = onShow;
  }
}

class _RenderInlineEditorReveal extends RenderProxyBox {
  _RenderInlineEditorReveal(this.onShow);

  bool Function(RenderObject, Rect?, Duration, Curve) onShow;

  @override
  void showOnScreen({
    RenderObject? descendant,
    Rect? rect,
    Duration duration = Duration.zero,
    Curve curve = Curves.ease,
  }) {
    if (descendant != null && onShow(descendant, rect, duration, curve)) return;
    super.showOnScreen(descendant: descendant, rect: rect, duration: duration, curve: curve);
  }
}

// _buildRow returns the forward child's complete framework wrapper, including
// its salted key. The inherited findIndexByKey translates it on reorder.
class _ForwardRowDelegate extends SliverChildBuilderDelegate {
  const _ForwardRowDelegate(super.builder, {required int super.childCount, required super.findChildIndexCallback});

  @override
  Widget? build(BuildContext context, int index) => index < 0 || index >= childCount! ? null : builder(context, index);
}

/// 列表顶端:加载更早历史时的小环;没有更多时什么也不画。
class _HistoryHeader extends StatelessWidget {
  const _HistoryHeader({required this.loading, required this.hasMore});

  final bool loading;
  final bool hasMore;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final fluid = AppMotion.fluid(context);
    return SmoothSize(
      duration: AppMotion.of(context, AppMotion.quick),
      curve: AppMotion.std,
      child: !loading && !hasMore
          ? const SizedBox.shrink()
          : SizedBox(
              height: 48,
              child: Center(
                child: AnimatedSwitcher(
                  duration: AppMotion.of(context, AppMotion.quick),
                  child: loading
                      ? fluid
                            ? QuietArc(key: const ValueKey('loading'), size: 16, color: primary)
                            : SizedBox.square(
                                key: const ValueKey('loading'),
                                dimension: 16,
                                child: CircularProgressIndicator(strokeWidth: 1.8, color: primary),
                              )
                      : const SizedBox.shrink(key: ValueKey('idle')),
                ),
              ),
            ),
    );
  }
}

/// 回到底部:输入条右上方的 chrome 玻璃圆钮(44 / 图标 22,与顶栏圆钮
/// 同规格);离开期间有新内容加主色角标。有待确认的审批 / 提问时换成一枚
/// 同高的胶囊。两种形态之间交叉淡变。
class _JumpToBottom extends StatelessWidget {
  const _JumpToBottom({
    required this.visible,
    required this.hasNew,
    required this.newCount,
    required this.waiting,
    required this.onTap,
  });

  final ValueListenable<bool> visible;
  final ValueListenable<bool> hasNew;
  final ValueListenable<int> newCount;
  final int waiting;
  final VoidCallback onTap;

  static const _size = 44.0;
  static const _fluidOffset = 10.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dsh = DshColors.of(context);
    final quick = AppMotion.of(context, AppMotion.quick);
    final fluid = AppMotion.fluid(context);
    final popDuration = AppMotion.of(context, AppMotion.popCurve.duration);

    final pill = DshSurface(
      key: const ValueKey('waiting'),
      tier: SurfaceTier.chrome,
      stadium: true,
      onTap: onTap,
      child: SizedBox(
        height: _size,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(AppIcons.approval, size: 18, color: dsh.warning),
              const SizedBox(width: 8),
              RollingCount(l10n.chatWaitingCount(waiting), style: AppType.tabular(theme.textTheme.labelLarge!)),
              const SizedBox(width: 4),
              Icon(AppIcons.scrollToBottom, size: 18, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );

    final circle = SizedBox.square(
      key: const ValueKey('jump'),
      dimension: _size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DshSurface(
              tier: SurfaceTier.chrome,
              circle: true,
              onTap: onTap,
              child: Center(child: Icon(AppIcons.scrollToBottom, size: 22, color: colors.onSurface)),
            ),
          ),
          // 无新增计数但有流式续写时，角标圆心落在圆钮 45° 的边上(离右上角 22·(1−cos45°) ≈ 6.4)。
          Positioned(
            top: 2,
            right: 2,
            child: ValueListenableBuilder<bool>(
              valueListenable: hasNew,
              builder: (context, fresh, _) => ValueListenableBuilder<int>(
                valueListenable: newCount,
                builder: (context, count, _) {
                  final showDot = fresh && count == 0;
                  return AnimatedScale(
                    scale: showDot ? 1 : 0,
                    duration: fluid && showDot ? popDuration : quick,
                    curve: fluid && showDot ? AppMotion.popCurve : AppMotion.std,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.surface, width: 1.5),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          // 非贴底收到新消息行时显示未读数小徽章（>99 记 99+），灵动档滚动数字。
          Positioned(
            top: -4,
            right: -4,
            child: ValueListenableBuilder<int>(
              valueListenable: newCount,
              builder: (context, count, _) {
                final showBadge = count > 0;
                return AnimatedScale(
                  scale: showBadge ? 1 : 0.9,
                  duration: fluid && showBadge ? popDuration : quick,
                  curve: fluid && showBadge ? AppMotion.popCurve : AppMotion.enter,
                  child: AnimatedOpacity(
                    opacity: showBadge ? 1 : 0,
                    duration: quick,
                    child: showBadge ? _UnreadCountBadge(count: count) : const SizedBox.shrink(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );

    return ValueListenableBuilder<bool>(
      valueListenable: visible,
      builder: (context, show, _) {
        final offsetY = fluid && !show ? _fluidOffset : 0.0;
        return IgnorePointer(
          ignoring: !show,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: offsetY),
            duration: fluid && show ? popDuration : quick,
            curve: fluid && show ? AppMotion.popCurve : AppMotion.exit,
            builder: (context, dy, child) => Transform.translate(offset: Offset(0, dy), child: child),
            child: AnimatedScale(
              scale: show ? 1 : (fluid ? 0.6 : 0.8),
              duration: fluid && show ? popDuration : quick,
              curve: fluid && show ? AppMotion.popCurve : AppMotion.enter,
              child: AnimatedOpacity(
                opacity: show ? 1 : 0,
                duration: quick,
                child: Semantics(
                  button: true,
                  label: waiting > 0 ? l10n.chatWaitingBackToBottom(waiting) : l10n.chatBackToBottom,
                  excludeSemantics: true,
                  onTap: onTap,
                  child: AnimatedSwitcher(
                    duration: quick,
                    layoutBuilder: (current, previous) =>
                        Stack(alignment: Alignment.centerRight, children: [...previous, ?current]),
                    child: waiting > 0 ? pill : circle,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 回到底部圆钮右上角的紧凑未读数徽章（超 99 记 `99+`）。
class _UnreadCountBadge extends StatelessWidget {
  const _UnreadCountBadge({required this.count});

  final int count;

  static const _height = 18.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final label = count > 99 ? '99+' : '$count';
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: _height, minHeight: _height, maxHeight: _height),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: colors.primary,
          shape: StadiumBorder(side: BorderSide(color: colors.surface, width: 1.5)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Center(
            widthFactor: 1,
            child: RollingCount(
              label,
              textScaler: TextScaler.noScaling,
              style: AppType.tabular(
                theme.textTheme.labelSmall!.copyWith(
                  fontSize: 10.5,
                  color: colors.onPrimary,
                  fontWeight: FontWeight.w600,
                  height: 1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 贴底跟随:跟随中(且这一刻本来就停在末尾)内容高度一变,在同一次布局
/// 里把位置放到新的末尾。拖动、惯性滚动中不插手。
///
/// 默认的 [RangeMaintainingScrollPhysics] 只在"变矮且越界"时夹回范围,而
/// 且上一帧刚 `jumpTo` 过就不夹:那一帧末尾露出一道缝,再由回弹动画收回,
/// 看起来像被往上推了一下。
class _FollowPhysics extends ScrollPhysics {
  const _FollowPhysics(this.follows, {required this.glides, super.parent});

  final bool Function() follows;

  /// A taller list is left for the glide to catch up with. Shorter still lands at once:
  /// a gap at the bottom can't wait.
  final bool Function() glides;

  @override
  _FollowPhysics applyTo(ScrollPhysics? ancestor) =>
      _FollowPhysics(follows, glides: glides, parent: buildParent(ancestor));

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) {
    final adjusted = super.adjustPositionForNewDimensions(
      oldPosition: oldPosition,
      newPosition: newPosition,
      isScrolling: isScrolling,
      velocity: velocity,
    );
    if (isScrolling || velocity != 0 || !follows()) return adjusted;
    // 上一帧之后可能刚追过底(帧后 jumpTo):看当前位置,也看上次记下的。
    final at = newPosition.pixels > oldPosition.pixels ? newPosition.pixels : oldPosition.pixels;
    if (oldPosition.maxScrollExtent - at > 1 && !glides()) return adjusted;
    if (glides() && newPosition.maxScrollExtent >= at) return adjusted;
    return newPosition.maxScrollExtent;
  }
}

/// Keeps the center anchor while removing the viewport's artificial leading
/// gap using the same (possibly estimated) sliver geometry as the viewport.
/// Near the leading edge, a short reverse segment is fully laid out and its
/// extent is exact. Long reverse segments keep Flutter's original extent.
/// If all content fits, the bounds coincide and dragging cannot move it away
/// from the top.
class _TopBoundedScrollController extends ScrollController {
  _TopBoundedScrollController(this.leadingBoundary, this.prependCorrection);

  final double? Function() leadingBoundary;
  final double Function() prependCorrection;

  @override
  ScrollPosition createScrollPosition(ScrollPhysics physics, ScrollContext context, ScrollPosition? oldPosition) =>
      _TopBoundedScrollPosition(
        leadingBoundary: leadingBoundary,
        prependCorrection: prependCorrection,
        physics: physics,
        context: context,
        initialPixels: initialScrollOffset,
        keepScrollOffset: keepScrollOffset,
        oldPosition: oldPosition,
        debugLabel: debugLabel,
      );
}

class _TopBoundedScrollPosition extends ScrollPositionWithSingleContext {
  _TopBoundedScrollPosition({
    required this.leadingBoundary,
    required this.prependCorrection,
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
  });

  final double? Function() leadingBoundary;
  final double Function() prependCorrection;

  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    // The slivers now have actual geometry. Retry this layout at the same
    // readable row, without estimating heights or ending a drag/fling.
    final correction = prependCorrection();
    if (correction.abs() > precisionErrorTolerance) {
      correctBy(correction);
      return false;
    }
    if (minScrollExtent == 0) {
      final leading = leadingBoundary();
      if (leading != null && leading.isFinite && leading > 0) {
        minScrollExtent = leading;
        maxScrollExtent = math.max(leading, maxScrollExtent);
      }
    }
    // ScrollPosition skips dimension correction on its first layout. Correct
    // that initial position here and ask the same viewport layout to retry;
    // otherwise a short chat would paint at the old anchor for one frame.
    // A collapsed range is also non-scrollable while a fling is active.
    // RangeMaintainingScrollPhysics otherwise retains an out-of-range offset
    // at nonzero velocity and springs a now-short chat back over later frames.
    if (!hasContentDimensions || minScrollExtent == maxScrollExtent) {
      // The initial running turn can fill the forward segment: land at its
      // end in this layout, without painting the center for one frame first.
      final initial = hasContentDimensions ? pixels.clamp(minScrollExtent, maxScrollExtent) : maxScrollExtent;
      if (initial != pixels) {
        correctPixels(initial);
        return false;
      }
    }
    return super.applyContentDimensions(minScrollExtent, maxScrollExtent);
  }
}

/// A tap on iOS's status bar: the framework's Scaffold asks the nearest primary scroll controller to
/// go to 0, and this one hands that to the conversation, whose list has its own top.
class StatusBarTop extends ScrollController {
  VoidCallback? onTap;

  @override
  bool get hasClients => true;

  @override
  Future<void> animateTo(double offset, {required Duration duration, required Curve curve}) async => onTap?.call();
}

/// A theme pack's mark between two turns, in the middle of the gap above the
/// turn's first message and as wide as the reading column's text.
class _TurnDividerDecoration extends Decoration {
  const _TurnDividerDecoration(this.style, this.color, this.gap, this.gutter);

  final ThemeTurnDivider style;
  final Color color;
  final double gap;
  final double gutter;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _TurnDividerPainter(this);

  @override
  bool operator ==(Object other) =>
      other is _TurnDividerDecoration &&
      other.style == style &&
      other.color == color &&
      other.gap == gap &&
      other.gutter == gutter;

  @override
  int get hashCode => Object.hash(style, color, gap, gutter);
}

class _TurnDividerPainter extends BoxPainter {
  _TurnDividerPainter(this._mark);

  final _TurnDividerDecoration _mark;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final y = offset.dy + _mark.gap / 2;
    final left = offset.dx + _mark.gutter;
    final right = offset.dx + configuration.size!.width - _mark.gutter;
    final paint = Paint()
      ..color = _mark.color
      ..strokeWidth = 1;
    switch (_mark.style) {
      case ThemeTurnDivider.none:
        break;
      case ThemeTurnDivider.hairline:
        canvas.drawLine(Offset(left, y), Offset(right, y), paint);
      case ThemeTurnDivider.dashed:
        for (var x = left; x < right; x += 8) {
          canvas.drawLine(Offset(x, y), Offset(math.min(x + 4, right), y), paint);
        }
      case ThemeTurnDivider.dots:
        final centre = (left + right) / 2;
        for (final dx in const [-8.0, 0.0, 8.0]) {
          canvas.drawCircle(Offset(centre + dx, y), 1.5, paint);
        }
      case ThemeTurnDivider.fade:
        final rect = Rect.fromLTWH(left, y - 0.5, math.max(1, right - left), 1);
        final fadePaint = Paint()
          ..shader = LinearGradient(
            colors: [_mark.color.withValues(alpha: 0), _mark.color, _mark.color, _mark.color.withValues(alpha: 0)],
            stops: const [0.0, 0.22, 0.78, 1.0],
          ).createShader(rect);
        canvas.drawRect(rect, fadePaint);
    }
  }
}
