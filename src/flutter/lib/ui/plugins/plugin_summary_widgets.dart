import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// The detail sheet's head: the big icon, the name (two lines at most), one
/// quiet line, then the tags.
class PluginHero extends StatelessWidget {
  const PluginHero({
    super.key,
    required this.avatar,
    required this.title,
    this.subtitle = '',
    this.subtitleMaxLines = 1,
    this.monoSubtitle = false,
    this.badges = const [],
  });

  final Widget avatar;
  final String title;
  final String subtitle;
  final int subtitleMaxLines;
  final bool monoSubtitle;
  final List<Widget> badges;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = DshColors.of(context);
    return Row(
      children: [
        avatar,
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(height: 1.3),
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: subtitleMaxLines,
                  overflow: TextOverflow.ellipsis,
                  style: monoSubtitle
                      ? AppType.monoLabel(color: colors.textTertiary)
                      : theme.textTheme.bodySmall?.copyWith(color: colors.textTertiary),
                ),
              ],
              if (badges.isNotEmpty) ...[const SizedBox(height: 8), Wrap(spacing: 6, runSpacing: 6, children: badges)],
            ],
          ),
        ),
      ],
    );
  }
}

/// Three equal cells of numbers, app-store style: value on top, a small
/// label under it, hairlines between.
class PluginStats extends StatelessWidget {
  const PluginStats(this.cells, {super.key});

  final List<(String value, String label)> cells;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = DshColors.of(context);
    final line = theme.colorScheme.outlineVariant.withValues(alpha: 0.7);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, (value, label)) in cells.indexed) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: VerticalDivider(width: 1, thickness: 0.5, color: line),
              ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.tabular(theme.textTheme.titleMedium!.copyWith(height: 1.3)),
                  ),
                  const SizedBox(height: 2),
                  Text(label, style: theme.textTheme.labelSmall?.copyWith(color: colors.textTertiary)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
