import 'package:dsh_client/dsh_client.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// What the chat lends a card: generate again, or take a picture back into
/// generation mode. Null fields leave their actions out.
class MediaCardActions extends InheritedWidget {
  const MediaCardActions({super.key, this.regenerate, this.revise, this.edit, this.makeVideo, required super.child});

  /// ↻: the same request again.
  final void Function(MediaMeta meta)? regenerate;

  /// 修改 on a refused description: it goes back into the composer, in
  /// generation mode.
  final void Function(MediaMeta meta)? revise;

  /// ⋯ › 编辑: into generation mode with [MediaItem] in the tray.
  final void Function(MediaMeta meta, MediaItem item)? edit;

  /// ⋯ › 做成视频: video mode, the picture as its first frame.
  final void Function(MediaMeta meta, MediaItem item)? makeVideo;

  static MediaCardActions? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MediaCardActions>();

  @override
  bool updateShouldNotify(MediaCardActions oldWidget) =>
      regenerate != oldWidget.regenerate ||
      revise != oldWidget.revise ||
      edit != oldWidget.edit ||
      makeVideo != oldWidget.makeVideo;
}

/// A small label over a picture: 60% black, white text, radius 8, 20 high —
/// readable on any picture, the same in both themes.
class MediaOverlayLabel extends StatelessWidget {
  const MediaOverlayLabel({super.key, required this.text});

  final String text;

  static const height = 20.0;

  @override
  Widget build(BuildContext context) {
    final style = AppType.tabular(
      Theme.of(context).textTheme.labelSmall!.copyWith(color: Colors.white, height: 1.2, fontSize: 11.5),
    );
    // Hugs its text wherever it is put (no alignment: that would stretch it).
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: ShapeDecoration(color: Colors.black.withValues(alpha: 0.6), shape: roundedBorder(8)),
      child: Center(widthFactor: 1, child: Text(text, maxLines: 1, style: style)),
    );
  }
}
