import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import './dsh_ui_model.dart';
import './dsh_ui_plugin.dart' show PluginActionHandler, PluginImageResolver;
import './dsh_ui_style.dart';

/// 插件视图的上下文：点按交给谁、同源图片怎么取、要不要播生长动画。
/// 有它就按插件视图画（options / confirm 走 invoke）；[onAction] 为 null 时
/// 只读：`actions`、`confirm` 不显示，`options` 只读，`list` 行不可点。
class DshUiPluginScope extends InheritedWidget {
  const DshUiPluginScope({super.key, this.onAction, this.imageResolver, this.animate = false, required super.child});

  final PluginActionHandler? onAction;
  final PluginImageResolver? imageResolver;
  final bool animate;

  bool get interactive => onAction != null;

  static DshUiPluginScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DshUiPluginScope>();

  /// 插件视图里不画的组件（容器据此跳过，不留空位）：空的按钮组（没有
  /// 按钮就什么都不画，不写「暂无数据」）；只读时的按钮组和确认；以及只
  /// 装着它们的容器。
  static bool hides(BuildContext context, DshUiNode node) {
    final scope = maybeOf(context);
    if (scope == null) return false;
    final readOnly = !scope.interactive;
    bool hidden(DshUiNode n) => switch (n) {
      DshUiEmpty(type: 'actions') => true,
      DshUiActions() || DshUiConfirm() => readOnly,
      DshUiLayout(:final children) => children.isNotEmpty && children.every(hidden),
      _ => false,
    };
    return hidden(node);
  }

  @override
  bool updateShouldNotify(DshUiPluginScope old) =>
      old.onAction != onAction || old.imageResolver != imageResolver || old.animate != animate;
}

Color? dshUiToneColor(BuildContext context, DshUiTone? tone) {
  final dsh = DshColors.of(context);
  return switch (tone) {
    DshUiTone.good => dsh.success,
    DshUiTone.warn => dsh.warning,
    DshUiTone.bad => dsh.danger,
    DshUiTone.info => dsh.info,
    DshUiTone.muted => dsh.textTertiary,
    null => null,
  };
}

/// 插件视图的 `text`：段落、换行、`**粗体**`、`` `行内代码` ``。链接只显示
/// 文字，图片只显示替代文字；其余按原文。不经 Markdown，不会加载任何东西。
class DshUiPlainText extends StatelessWidget {
  const DshUiPlainText(this.text, {super.key, this.muted = false});

  final String text;
  final bool muted;

  static final _inline = RegExp(r'\*\*(.+?)\*\*|`([^`\n]+)`|!\[([^\]\n]*)\]\([^)\n]*\)|\[([^\]\n]+)\]\([^)\n]*\)');

  static List<InlineSpan> spans(String text, TextStyle style, TextStyle code) {
    final out = <InlineSpan>[];
    var at = 0;
    for (final m in _inline.allMatches(text)) {
      if (m.start > at) out.add(TextSpan(text: text.substring(at, m.start)));
      if (m.group(1) case final bold?) {
        out.add(
          TextSpan(
            text: bold,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        );
      } else if (m.group(2) case final c?) {
        out.add(TextSpan(text: c, style: code));
      } else {
        out.add(TextSpan(text: m.group(3) ?? m.group(4)));
      }
      at = m.end;
    }
    if (at < text.length) out.add(TextSpan(text: text.substring(at)));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = muted
        ? AppType.chatBody(context, scale: 0.9, color: theme.colorScheme.onSurfaceVariant)
        : AppType.chatBody(context, color: theme.colorScheme.onSurface);
    final code = AppType.mono(
      size: (style.fontSize ?? 16) * 0.88,
      color: style.color,
      height: style.height ?? 1.55,
    ).copyWith(backgroundColor: context.dshUiWell);
    final paragraphs = text
        .replaceAll('\r\n', '\n')
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < paragraphs.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Text.rich(TextSpan(style: style, children: spans(paragraphs[i], style, code))),
        ],
      ],
    );
  }
}

/// 一行小字说明（截断、失效）。
class DshUiNote extends StatelessWidget {
  const DshUiNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: DshColors.of(context).textTertiary, fontSize: 12),
    );
  }
}
