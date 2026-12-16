part of './backdrop.dart';

/// What the nearest [AppBackdrop] paints, for the [BackdropVeil]s over it.
class _BackdropScope extends InheritedWidget {
  const _BackdropScope({required this.picture, required this.pack, required super.child});

  final BackdropPicture? picture;
  final _PackLook? pack;

  static _BackdropScope? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_BackdropScope>();

  @override
  bool updateShouldNotify(_BackdropScope old) => old.picture != picture || old.pack != pack;
}

/// [AppBackdrop] 的一角:同一张背景,只画底部 [solidHeight] + [feather] 这一条,
/// 底部 [solidHeight] 实心,往上 [feather] 缓缓淡出。
///
/// 叠在滚动内容之上、浮动控件(输入条、思考胶囊)之下:内容滑到控件后面时
/// 淡出,控件之间的缝里只露背景,底色不跟着滚动内容闪、也不出现割裂的缝。
/// 不用遮罩去裁内容本身,是因为列表里的玻璃卡片要采样真背景做模糊。
///
/// 渐变和光晕按整屏尺寸算(与 [AppBackdrop] 相同),从页面顶端画起、只留
/// 这一条,所以和真背景严丝合缝;键盘弹起页面变矮时也对得上。要求铺满
/// 整页、和页面左上角对齐。分栏布局里的一栏(宽屏的聊天栏、详情栏)由
/// [BackdropFrame] 告知它在整张背景里的位置,照样对得上。
class BackdropVeil extends StatelessWidget {
  const BackdropVeil({
    super.key,
    required this.solidHeight,
    double? feather,
    this.featherListenable,
    this.glow = true,
    this.progressiveBlur = false,
    this.blurSigma = 8,
  }) : _feather = feather ?? 14,
       fromTop = false;

  /// 顶部版:从顶边往下 [height] 实心,再往下 [feather] 缓缓淡出(页面顶栏
  /// 后面)。同样要铺满整页、和页面左上角对齐。
  BackdropVeil.top({
    super.key,
    required double height,
    double? feather,
    this.featherListenable,
    this.glow = true,
    this.progressiveBlur = false,
    this.blurSigma = 8,
  }) : solidHeight = _FixedHeight(height),
       _feather = feather ?? 14,
       fromTop = true;

  /// Maps a 0..1 progress [ValueListenable] into a feather height listenable so
  /// dynamic scroll veils repaint without rebuilding [BackdropVeil].
  static ValueListenable<double> lerpFeather(ValueListenable<double> progress, double begin, double end) =>
      _LerpDoubleListenable(progress, begin, end);

  /// 从底边往上实心的高度。由页面布局在排好浮动控件时写入:遮罩画在布局
  /// 之后,不经过重建,这一帧就按新高度画,和控件严丝合缝。
  final ValueListenable<double> solidHeight;

  final double _feather;

  /// 实心区之外(底部版在上、顶部版在下)的淡出高度。
  double get feather => featherListenable?.value ?? _feather;

  /// 可选动态羽化高度监听源；传入时覆盖 [feather]，仅触发重绘而不重建组件树。
  final ValueListenable<double>? featherListenable;
  final bool glow;

  /// 在羽化淡出区下方叠一层 [ProgressiveBlur]（受 `AppMotion.progressiveBlur` 门控）。
  final bool progressiveBlur;

  /// [progressiveBlur] 开启时的最贴边最大模糊半径 σ。
  final double blurSigma;

  /// 顶部版([BackdropVeil.top])。
  final bool fromTop;

  @override
  Widget build(BuildContext context) {
    final s = DshSurfaces.of(context);
    final frame = BackdropFrame.maybeOf(context);
    final scope = _BackdropScope.of(context);
    final area = frame?.area ?? MediaQuery.sizeOf(context);
    final origin = frame?.origin ?? Offset.zero;
    final pixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
    final featherSignal = featherListenable ?? _FixedHeight(_feather);
    final band = CustomPaint(
      size: Size.infinite,
      painter: _VeilPainter(
        solidHeight: solidHeight,
        feather: featherSignal,
        fromTop: fromTop,
        backdrop: _BackdropPainter(
          top: s.backdropTop,
          bottom: s.backdropBottom,
          glowPrimary: glow ? s.glowPrimary : null,
          glowSecondary: glow ? s.glowSecondary : null,
          area: area,
          origin: origin,
          picture: scope?.picture,
          // The backdrop's own, its decoded picture with it; a band with no backdrop over it
          // still gets the theme's glows and texture.
          pack: scope == null ? _PackLook.of(context) : scope.pack,
          pixelRatio: pixelRatio,
        ),
      ),
    );
    final useProgressiveBlur = progressiveBlur && AppMotion.progressiveBlur(context);
    final video = scope?.picture?.video;
    final Widget content = !useProgressiveBlur && video == null
        ? band
        : Stack(
            fit: StackFit.expand,
            children: [
              if (useProgressiveBlur)
                _ProgressiveVeilBlur(
                  solidHeight: solidHeight,
                  feather: featherSignal,
                  fromTop: fromTop,
                  maxSigma: blurSigma,
                ),
              if (video == null)
                band
              else
                // Once the live video texture is playing at full opacity, hide the
                // static poster veil behind [_VideoBand] so the frozen first frame
                // cannot bleed through the feathered edge.
                ListenableBuilder(
                  listenable: Listenable.merge([video.clip, scope!.picture!.fade]),
                  builder: (context, child) =>
                      video.clip.texture != null && scope.picture!.fade.value >= 1 ? const SizedBox.shrink() : child!,
                  child: band,
                ),
              if (video != null)
                _VideoBand(
                  video: video,
                  fade: scope!.picture!.fade,
                  area: area,
                  origin: origin,
                  solidHeight: solidHeight,
                  feather: featherSignal,
                  fromTop: fromTop,
                ),
            ],
          );
    return IgnorePointer(
      // A layer of its own: a moving picture's next frame repaints the band, not the bars and
      // the list around it.
      child: RepaintBoundary(child: content),
    );
  }
}

/// 在 [BackdropVeil] 的羽化淡出区后叠 [ProgressiveBlur]，用 [SingleChildLayoutDelegate]
/// 同步响应 [solidHeight] 布局变化，避免布局阶段写 `ValueNotifier` 触发 mid-layout rebuild。
class _ProgressiveVeilBlur extends StatelessWidget {
  const _ProgressiveVeilBlur({
    required this.solidHeight,
    required this.feather,
    required this.fromTop,
    required this.maxSigma,
  });

  final ValueListenable<double> solidHeight;
  final ValueListenable<double> feather;
  final bool fromTop;
  final double maxSigma;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: feather,
    builder: (context, f, _) {
      if (f <= 0) return const SizedBox.shrink();
      return CustomSingleChildLayout(
        delegate: _ProgressiveVeilBlurDelegate(solidHeight: solidHeight, feather: feather, fromTop: fromTop),
        // LayoutBuilder runs synchronously inside CustomSingleChildLayout's layout
        // pass whenever solidHeight changes the overlap in 0..6, keeping
        // occludedEdge exact without triggering setState during performLayout.
        child: LayoutBuilder(
          builder: (context, constraints) {
            final overlap = math.min(math.max(0.0, solidHeight.value), 6.0);
            return ProgressiveBlur(
              direction: fromTop ? AxisDirection.up : AxisDirection.down,
              height: constraints.maxHeight,
              maxSigma: maxSigma,
              occludedEdge: math.max(0.0, overlap - 1.0),
            );
          },
        ),
      );
    },
  );
}

class _ProgressiveVeilBlurDelegate extends SingleChildLayoutDelegate {
  _ProgressiveVeilBlurDelegate({required this.solidHeight, required this.feather, required this.fromTop})
    : super(relayout: feather is _FixedHeight ? solidHeight : Listenable.merge([solidHeight, feather]));

  final ValueListenable<double> solidHeight;
  final ValueListenable<double> feather;
  final bool fromTop;

  double get _overlap => math.min(math.max(0.0, solidHeight.value), 6.0);

  double get _blurHeight => solidHeight.value + feather.value <= 0 ? 0.0 : feather.value + _overlap;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tightFor(width: constraints.maxWidth, height: _blurHeight);

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final offset = math.max(0.0, solidHeight.value - _overlap);
    return Offset(0, fromTop ? offset : math.max(0.0, size.height - offset - childSize.height));
  }

  @override
  bool shouldRelayout(_ProgressiveVeilBlurDelegate oldDelegate) =>
      oldDelegate.solidHeight != solidHeight || oldDelegate.feather != feather || oldDelegate.fromTop != fromTop;
}

/// [BackdropVeil]'s band of a playing clip: the clip laid out over the whole backdrop (from the
/// page's [origin] in it), shown only in the band, feathered as the band is.
class _VideoBand extends StatelessWidget {
  const _VideoBand({
    required this.video,
    required this.fade,
    required this.area,
    required this.origin,
    required this.solidHeight,
    required this.feather,
    required this.fromTop,
  });

  final BackdropVideo video;
  final Animation<double> fade;
  final Size area;
  final Offset origin;
  final ValueListenable<double> solidHeight;
  final ValueListenable<double> feather;
  final bool fromTop;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final page = constraints.biggest;
      final listenable = feather is _FixedHeight ? solidHeight : Listenable.merge([solidHeight, feather]);
      return ListenableBuilder(
        listenable: listenable,
        builder: (context, _) {
          final solid = solidHeight.value;
          final f = feather.value;
          final band = (solid + f).clamp(0.0, page.height);
          if (band <= 0) return const SizedBox.shrink();
          final rect = fromTop
              ? Rect.fromLTWH(0, 0, page.width, band)
              : Rect.fromLTWH(0, page.height - band, page.width, band);
          final cushion = f > 0 ? _VeilPainter.edgeCushion : 0.0;
          // The clip's open edge on a whole device pixel: a fractional one is rounded out by the
          // engine, and that extra row read as a hairline across the page above the bar.
          final dpr = MediaQuery.devicePixelRatioOf(context);
          final maskedRect = fromTop
              ? Rect.fromLTRB(0, 0, page.width, math.min(page.height, ((rect.bottom + cushion) * dpr).ceil() / dpr))
              : Rect.fromLTRB(0, math.max(0.0, ((rect.top - cushion) * dpr).floor() / dpr), page.width, page.height);
          final edge = (f / band).clamp(0.0, 1.0);
          // The veil's eased ramp, as a mask over the band.
          final samples = f > 16 ? 16 : 8;
          final stops = <double>[];
          final colors = <Color>[];
          for (var i = 0; i <= samples; i++) {
            final t = i / samples;
            final alpha = Curves.easeInOutCubic.transform(t);
            stops.add(fromTop ? 1 - edge + edge * t : edge * t);
            colors.add(Colors.black.withValues(alpha: fromTop ? 1 - alpha : alpha));
          }
          if (fromTop) {
            stops.insert(0, 0);
            colors.insert(0, Colors.black);
          } else {
            stops.add(1);
            colors.add(Colors.black);
          }
          final bandInArea = rect.shift(origin);
          final maskedInArea = maskedRect.shift(origin);
          final pad = math.max(cushion, video.sigma > 0 ? 3 * video.sigma : 0.0);
          final sample = bandInArea.inflate(pad).intersect(Offset.zero & area);
          if (sample.isEmpty) return const SizedBox.shrink();
          // Anchor the ShaderMask directly to the pixel-snapped [maskedRect] so the
          // offscreen dstIn layer allocates only the ~100dp band instead of the full
          // screen, while [edgeCushion] keeps every rounded-out boundary strictly at alpha 0.
          final localRect = rect.shift(-maskedRect.topLeft);
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fromRect(
                rect: maskedRect,
                child: FadeTransition(
                  opacity: fade,
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (_) => LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: colors,
                      stops: stops,
                    ).createShader(localRect),
                    child: ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.topLeft,
                        minWidth: sample.width,
                        maxWidth: sample.width,
                        minHeight: sample.height,
                        maxHeight: sample.height,
                        child: Transform.translate(
                          offset: sample.topLeft - maskedInArea.topLeft,
                          child: _ClipLayer(video: video, area: area, region: sample),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

