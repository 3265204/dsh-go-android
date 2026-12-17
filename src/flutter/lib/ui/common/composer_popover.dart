import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';
import '../theme/shapes.dart';
import '../theme/theme_style.dart';
import './smooth_size.dart';

/// Slash commands, file mentions and group members sit above live messages.
/// Paint one opaque surface so the conversation never shows through.
class ComposerPopover extends StatelessWidget {
  const ComposerPopover({super.key, required this.label, required this.child});

  final String label;
  final Widget child;
  static const rowInset = 6.0;

  static OutlinedBorder rowShape(BuildContext context) {
    final style = DshThemeStyle.of(context);
    final radius = (style.scaleRadius(AppShape.xl) - rowInset).clamp(0.0, 44.0);
    return style.shapeFor(BorderRadius.circular(radius));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      label: label,
      child: Material(
        color: theme.dialogTheme.backgroundColor ?? theme.colorScheme.surfaceContainerHigh,
        shape: theme.dialogTheme.shape ?? AppShape.dialog,
        clipBehavior: Clip.antiAlias,
        child: SmoothSize(
          duration: AppMotion.of(context, AppMotion.quick),
          curve: AppMotion.std,
          alignment: Alignment.bottomCenter,
          child: child,
        ),
      ),
    );
  }
}
