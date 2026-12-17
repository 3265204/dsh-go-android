part of '../chat_screen.dart';

enum _Slot { body, pluginOverlay, veilBlur, veil, header, palette, composer }

/// 整页布局:先排输入条区域,挂在它上沿的东西(列表的下沿、底色遮罩、
/// 斜杠面板)在同一次布局里跟上。
///
/// 不走「帧后报高度、下一帧再 setState」:那样胶囊升起 / 收回的每一帧列表
/// 都晚一拍,最后一条消息和胶囊之间时而压住、时而露出一道缝。
class _ChatLayout extends MultiChildLayoutDelegate {
  _ChatLayout(this.veilHeight);

  /// 列表视口伸到输入条上沿以下的距离:底色从这里往下实心;静止贴底时向上羽化
  /// [bottomRestFeather]（恰好落在列表 8dp 底部留白内,末条消息保持清晰）,
  /// 向上回看有内容滑入底栏时平滑拓宽至 [bottomFeather]（32dp）并叠渐进模糊。
  static const overlap = 12.0;

  /// 底部羽化与渐进模糊带高度（静止 20dp 不碰末条消息，滚动延伸时扩至 44dp 平滑溶解）。
  static const bottomRestFeather = 20.0;
  static const bottomFeather = 44.0;
  static const bottomBlurOverlap = 6.0;
  static const bottomBlurHeight = bottomFeather + bottomBlurOverlap;

  /// 斜杠面板离屏幕两边、离输入条上沿的距离。
  static const _side = 12.0;
  static const _gap = 6.0;

  /// 写给底色遮罩:从输入条上沿往下 [overlap] 起实心,到页面底。遮罩在
  /// 布局之后才画,这一帧就按新高度画。
  final ValueNotifier<double> veilHeight;

  @override
  void performLayout(Size size) {
    final width = size.width;
    // Height unbounded, as under a bottom-anchored Positioned: the slots
    // shrink-wrap their content (their Centers would fill a bounded height).
    final along = BoxConstraints(minWidth: width, maxWidth: width);
    final composer = layoutChild(_Slot.composer, along);
    final top = size.height - composer.height;
    positionChild(_Slot.composer, Offset(0, top));
    final bodyOverlap = math.min(overlap, composer.height);
    final solid = math.max(0.0, composer.height - bodyOverlap);
    veilHeight.value = solid;

    layoutChild(_Slot.body, BoxConstraints.tight(Size(width, math.max(0, top + bodyOverlap))));
    positionChild(_Slot.body, Offset.zero);
    final blurOffset = math.max(0.0, solid - bottomBlurOverlap);
    layoutChild(_Slot.veilBlur, BoxConstraints.tight(Size(width, bottomBlurHeight)));
    positionChild(_Slot.veilBlur, Offset(0, size.height - blurOffset - bottomBlurHeight));
    layoutChild(_Slot.veil, BoxConstraints.tight(size));
    positionChild(_Slot.veil, Offset.zero);
    final header = layoutChild(_Slot.header, along);
    positionChild(_Slot.header, Offset.zero);
    // Web content cannot paint or receive touches on native navigation/input.
    layoutChild(_Slot.pluginOverlay, BoxConstraints.tight(Size(width, math.max(0, top - header.height))));
    positionChild(_Slot.pluginOverlay, Offset(0, header.height));

    final paletteWidth = math.max(0.0, width - 2 * _side);
    final palette = layoutChild(_Slot.palette, BoxConstraints(minWidth: paletteWidth, maxWidth: paletteWidth));
    positionChild(_Slot.palette, Offset(_side, top - _gap - palette.height));
    if (uiTraceEnabled) {
      uiTrace('chat', 'slots', {
        'width': size.width,
        'height': size.height,
        'composerHeight': composer.height,
        'composerTop': top,
        'bodyHeight': math.max(0, top + bodyOverlap),
        'paletteHeight': palette.height,
      });
    }
  }

  @override
  bool shouldRelayout(_ChatLayout oldDelegate) => oldDelegate.veilHeight != veilHeight;
}

/// Captures the exact draft & connection ownership when opening the send-mode menu.
class _SendToolbarIntent {
  const _SendToolbarIntent({
    required this.scope,
    required this.sessionId,
    required this.client,
    required this.generation,
    required this.readyNumber,
    required this.text,
    required this.drafts,
    required this.quote,
  });

  final Object scope;
  final String sessionId;
  final DshClient? client;
  final MuxGeneration? generation;
  final int? readyNumber;
  final String text;
  final List<DraftAttachment> drafts;
  final String? quote;
}
