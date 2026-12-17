import 'package:material_ui/material_ui.dart';

import '../../feel/feel.dart';
import '../../l10n/l10n.dart';
import '../common/overview_card.dart' show OverviewChevron;
import '../theme/theme.dart';
import './index/spot_anchor.dart';
import './index/spots.dart';
import './settings_metrics.dart';

/// Round tinted icon for a settings row. [tint] picks one of the 8 fixed identity
/// pairs (pastel container + deep glyph). On hub pages every row of a group uses
/// the group's one tint.
class SettingsIcon extends StatelessWidget {
  const SettingsIcon(this.icon, {super.key, this.tint = 0, this.danger = false});

  final IconData icon;
  final int tint;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final colors = DshColors.of(context);
    final bg = danger ? colors.dangerContainer : colors.identity[tint % colors.identity.length];
    final fg = danger ? colors.onDangerContainer : colors.onIdentity[tint % colors.onIdentity.length];
    return DecoratedBox(
      decoration: ShapeDecoration(color: bg, shape: const CircleBorder()),
      child: SizedBox.square(
        dimension: SettingsMetrics.icon,
        child: Icon(icon, size: SettingsMetrics.iconGlyph, color: fg),
      ),
    );
  }
}

/// Secondary pages use a plain glyph in the same slot as a tinted icon.
class SettingsLineIcon extends StatelessWidget {
  const SettingsLineIcon(this.icon, {super.key, this.danger = false});

  final IconData icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final colors = DshColors.of(context);
    return SizedBox.square(
      dimension: SettingsMetrics.icon,
      child: Icon(
        icon,
        size: SettingsMetrics.lineGlyph,
        color: danger ? colors.danger : Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// The whole row is a tap target. Heights are minima so larger text can wrap.
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    this.icon,
    this.leading,
    this.title,
    this.spot,
    this.subtitle,
    this.subtitleStyle,
    this.trailing,
    this.onTap,
    this.tint = 0,
    this.danger = false,
    this.chevron,
    this.tinted = true,
    this.titleMaxLines,
  }) : assert(title != null || spot != null),
       assert(icon == null || leading == null);

  final IconData? icon;
  final Widget? leading;

  /// Defaults to [spot]'s title.
  final String? title;

  /// The row in the settings index: its anchor (key, search landing) and,
  /// unless [title] says otherwise, its title.
  final SettingSpot? spot;
  final String? subtitle;
  final TextStyle? subtitleStyle;

  /// Replaces the chevron (switches, spinners).
  final Widget? trailing;
  final VoidCallback? onTap;
  final int tint;
  final bool danger;

  /// Defaults to "has onTap and no trailing".
  final bool? chevron;

  /// False draws [icon] as a 20dp line icon ([SettingsLineIcon]) instead of a
  /// tinted disc: the default for rows on secondary pages.
  final bool tinted;

  /// Lines the title may take, cut with an ellipsis; null: as many as it needs.
  final int? titleMaxLines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = DshColors.of(context);
    final showChevron = chevron ?? (onTap != null && trailing == null);
    final endsInGlyph = showChevron || trailing != null;
    final icon = this.icon;
    final title = this.title ?? spot!.title(context.l10n);
    return anchorSpot(
      spot,
      InkWell(
        // Felt as a tap unless the row's own handler feels it (a switch's toggle).
        onTap: feelTap(onTap),
        splashFactory: rowSplash(context),
        highlightColor: scheme.onSurface.withValues(alpha: 0.05),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: subtitle == null ? SettingsMetrics.rowHeight : SettingsMetrics.rowHeightTwoLine,
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              SettingsMetrics.inset,
              6,
              endsInGlyph ? SettingsMetrics.trailingPad : SettingsMetrics.inset,
              6,
            ),
            child: Row(
              children: [
                if (leading != null || icon != null) ...[
                  if (leading != null)
                    SizedBox.square(
                      dimension: SettingsMetrics.icon,
                      child: Center(child: leading),
                    )
                  else if (tinted)
                    SettingsIcon(icon!, tint: tint, danger: danger)
                  else
                    SettingsLineIcon(icon!, danger: danger),
                  const SizedBox(width: SettingsMetrics.iconGap),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: titleMaxLines,
                        overflow: titleMaxLines == null ? null : TextOverflow.ellipsis,
                        style: settingsTitleStyle(context)?.copyWith(color: danger ? colors.danger : scheme.onSurface),
                      ),
                      if (subtitle case final sub?) ...[
                        const SizedBox(height: 1),
                        Text(
                          sub,
                          style: theme.textTheme.bodySmall?.copyWith(color: colors.textTertiary).merge(subtitleStyle),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing case final trailing?) ...[
                  const SizedBox(width: 8),
                  SwitchTheme(
                    data: SwitchTheme.of(context).copyWith(materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
                    child: trailing,
                  ),
                ],
                if (showChevron) ...[const SizedBox(width: 4), const OverviewChevron()],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Row with a switch; the whole row toggles.
class SettingsSwitchTile extends StatelessWidget {
  const SettingsSwitchTile({
    super.key,
    this.icon,
    this.title,
    this.spot,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.playSound = true,
    this.tint = 0,
    this.tinted = true,
  }) : assert(title != null || spot != null);

  final IconData? icon;

  /// Defaults to [spot]'s title.
  final String? title;
  final SettingSpot? spot;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Sound preference switches must not play a sample, even when turning off.
  final bool playSound;
  final int tint;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    void change(bool next) {
      if (playSound) {
        Feel.toggle(next);
      } else {
        Feel.haptic(next ? Haptic.on : Haptic.off);
      }
      onChanged!(next);
    }

    return MergeSemantics(
      child: SettingsTile(
        icon: icon,
        title: title,
        spot: spot,
        subtitle: subtitle,
        tint: tint,
        tinted: tinted,
        onTap: onChanged == null ? null : () => change(!value),
        trailing: Switch.adaptive(value: value, onChanged: onChanged == null ? null : change),
      ),
    );
  }
}
