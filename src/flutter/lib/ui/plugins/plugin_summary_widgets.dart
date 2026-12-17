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
