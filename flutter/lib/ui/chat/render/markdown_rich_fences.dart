import 'package:flutter/widgets.dart';

import '../dsh_ui/dsh_ui_app_block.dart';
import '../dsh_ui/dsh_ui_block.dart';
import './html_block.dart';
import './markdown_fence_renderer.dart';

/// Wires native cards and sandboxed web previews into app Markdown.
class MarkdownRichFences extends StatelessWidget {
  const MarkdownRichFences({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MarkdownFenceRenderer(buildFence: _build, child: child);
}

Widget? _build(String? language, String source, {required bool closed, required bool streaming}) {
  switch (language) {
    case 'dsh-ui':
      return DshUiBlock(source: source, streaming: streaming, closed: closed);
    case 'dsh-app':
      return DshUiAppBlock(source: source, streaming: streaming, closed: closed);
  }
  final lower = language?.toLowerCase();
  if ((lower == 'html' || lower == 'htm') && htmlPreviewSupported) {
    return HtmlFenceBlock(code: source, closed: closed);
  }
  return null;
}
