import 'package:flutter/widgets.dart';

typedef MarkdownFenceBuilder = Widget? Function(
  String? language,
  String source, {
  required bool closed,
  required bool streaming,
});

/// Optional presentation extension. The base Markdown renderer stays unaware of
/// which app widgets implement richer fences.
class MarkdownFenceRenderer extends InheritedWidget {
  const MarkdownFenceRenderer({super.key, required this.buildFence, required super.child});

  final MarkdownFenceBuilder buildFence;

  static MarkdownFenceBuilder? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<MarkdownFenceRenderer>()?.buildFence;

  @override
  bool updateShouldNotify(MarkdownFenceRenderer old) => old.buildFence != buildFence;
}
