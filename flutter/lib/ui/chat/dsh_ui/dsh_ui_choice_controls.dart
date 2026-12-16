import 'package:material_ui/material_ui.dart';

import '../../common/pressable.dart';
import '../../theme/app_icons.dart';
import '../../theme/theme.dart';
import './dsh_ui_model.dart' show DshUiOption;
import './dsh_ui_style.dart';
import './dsh_ui_style_scope.dart';

class DshUiOptionRow extends StatelessWidget {
  const DshUiOptionRow({
    super.key,
    required this.option,
    required this.multi,
    required this.selected,
    required this.answered,
    required this.settled,
    required this.busy,
    required this.enabled,
    required this.onTap,
  });

  final DshUiOption option;
  final bool multi;

  /// 打勾（多选里点过的、正在发出的、已答的）。
  final bool selected;

  /// 已答且被选中：强调色容器底。
  final bool answered;

  /// 视图已答：没被选的项淡下去。
  final bool settled;

  /// 正在发出这一项（单选）。
  final bool busy;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dsh = DshColors.of(context);
    final faded = (settled && !answered) || (!enabled && !answered && !selected && !busy);
    final fg = answered
        ? colors.onPrimaryContainer
        : faded
        ? colors.onSurfaceVariant
        : colors.onSurface;
    final fill = answered ? colors.primaryContainer : context.dshUiWell;
    final icon = selected
        ? (multi ? AppIcons.checkboxOn : AppIcons.radioOn)
        : (multi ? AppIcons.checkboxOff : AppIcons.radioOff);
    final duration = AppMotion.of(context, AppMotion.quick);
    final description = option.description;
    final styled = DshUiStyleScope.maybeOf(context) != null;
    return Semantics(
      button: enabled,
      selected: selected,
      enabled: enabled,
      child: Pressable(
        enabled: enabled,
        child: AnimatedOpacity(
          opacity: faded && !styled ? 0.6 : 1,
          duration: duration,
          child: Material(
            color: Colors.transparent,
            child: Ink(
              decoration: ShapeDecoration(color: fill, shape: roundedBorder(DshUiMetrics.wellRadius)),
              child: dshUiPluginInkWell(
                context,
                customBorder: roundedBorder(DshUiMetrics.wellRadius),
                onTap: enabled ? onTap : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: DshUiMetrics.control),
                  child: Padding(
                    padding: styled
                        ? const EdgeInsets.all(12)
                        : const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        SizedBox.square(
                          dimension: 20,
                          child: busy
                              ? Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: CircularProgressIndicator(strokeWidth: 2, color: colors.primary),
                                )
                              : AnimatedSwitcher(
                                  duration: duration,
                                  child: Icon(
                                    icon,
                                    key: ValueKey(icon),
                                    size: 20,
                                    color: selected
                                        ? colors.primary
                                        : (faded ? dsh.textDisabled : colors.onSurfaceVariant),
                                  ),
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                option.label,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: fg,
                                  fontWeight: answered ? FontWeight.w600 : FontWeight.w400,
                                ),
                              ),
                              if (description != null && description.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    description,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: answered ? colors.onPrimaryContainer : dsh.textTertiary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DshUiConfirmButton extends StatelessWidget {
  const DshUiConfirmButton({
    super.key,
    required this.label,
    required this.primary,
    required this.chosen,
    required this.settled,
    required this.busy,
    required this.enabled,
    required this.onTap,
  });

  final String label;

  /// 确认键：实心主色（可点时）。
  final bool primary;

  /// 已答且选的是这个。
  final bool chosen;

  /// 已答或已失效：不再是按钮的样子。
  final bool settled;
  final bool busy;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dsh = DshColors.of(context);
    final solid = primary && !settled && !chosen;
    final Color fill;
    final Color fg;
    if (chosen) {
      fill = colors.primaryContainer;
      fg = colors.onPrimaryContainer;
    } else if (solid) {
      fill = enabled || busy ? colors.primary : colors.primary.withValues(alpha: 0.4);
      fg = colors.onPrimary;
    } else {
      fill = context.dshUiWell;
      fg = settled || !enabled ? dsh.textTertiary : colors.onSurface;
    }
    final duration = AppMotion.of(context, AppMotion.quick);
    return Semantics(
      button: true,
      enabled: enabled,
      selected: chosen,
      child: Pressable(
        enabled: enabled,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: ShapeDecoration(color: fill, shape: const StadiumBorder()),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: enabled ? onTap : null,
              child: SizedBox(
                height: 44,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: duration,
                    child: busy
                        ? SizedBox.square(
                            key: const ValueKey('busy'),
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                          )
                        : Row(
                            key: ValueKey(chosen),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (chosen) ...[Icon(AppIcons.selected, size: 18, color: fg), const SizedBox(width: 6)],
                              Flexible(
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelLarge?.copyWith(color: fg),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Retains the legacy InkWell verbatim for v1. In v2, a focus/press outline
/// replaces translucent ink, keeping secondary text on its checked surface.
Widget dshUiPluginInkWell(
  BuildContext context, {
  ShapeBorder? customBorder,
  VoidCallback? onTap,
  required Widget child,
}) => DshUiStyleScope.maybeOf(context) == null
    ? InkWell(customBorder: customBorder, onTap: onTap, child: child)
    : _PluginInk(customBorder: customBorder, onTap: onTap, child: child);

class _PluginInk extends StatefulWidget {
  const _PluginInk({required this.customBorder, required this.onTap, required this.child});
  final ShapeBorder? customBorder;
  final VoidCallback? onTap;
  final Widget child;
  @override
  State<_PluginInk> createState() => _PluginInkState();
}

class _PluginInkState extends State<_PluginInk> {
  bool _focused = false;
  bool _highlighted = false;
  bool _hovered = false;
  @override
  Widget build(BuildContext context) {
    final shape = switch (widget.customBorder) {
      final OutlinedBorder border => border,
      _ => roundedBorder(AppShape.sm),
    };
    return InkWell(
      customBorder: shape,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      splashFactory: NoSplash.splashFactory,
      onFocusChange: (value) => setState(() => _focused = value),
      onHighlightChanged: (value) => setState(() => _highlighted = value),
      onHover: (value) => setState(() => _hovered = value),
      onTap: widget.onTap,
      child: DecoratedBox(
        key: const ValueKey('plugin-v2-ink-feedback'),
        position: DecorationPosition.foreground,
        decoration: ShapeDecoration(
          shape: shape.copyWith(
            side: _focused || _highlighted || _hovered
                ? BorderSide(color: Theme.of(context).colorScheme.primary, width: 2)
                : BorderSide.none,
          ),
        ),
        child: widget.child,
      ),
    );
  }
}
