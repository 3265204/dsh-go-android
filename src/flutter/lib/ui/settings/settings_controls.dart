import 'package:material_ui/material_ui.dart';

import '../../feel/feel.dart';
import '../../l10n/l10n.dart';
import '../common/segmented_pill.dart';
import '../theme/theme.dart';
import './index/spot_anchor.dart';
import './index/spots.dart';
import './settings_metrics.dart';
import './settings_tile.dart';

/// The slider track aligns with the title and the numeric readout above it.
///
/// [value] is 0–1 and lands on [steps] even steps (no tick marks: the track stays one quiet
/// line); [label] reads a value, a percent unless told otherwise. [onChanged] follows the
/// finger, [onChangeEnd] is the value let go on.
class SettingsSliderTile extends StatelessWidget {
  const SettingsSliderTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    required this.onChangeEnd,
    this.steps = defaultSteps,
    this.label = percent,
  });

  final String title;

  /// 0–1.
  final double value;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;
  final int steps;
  final String Function(double value) label;

  /// 5% steps.
  static const defaultSteps = 20;

  /// `0.3` as `30%`.
  static String percent(double v) => '${(v * 100).round()}%';

  double _snap(double v) => (v * steps).round() / steps;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final v = value.clamp(0.0, 1.0);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(SettingsMetrics.inset, 14, SettingsMetrics.inset, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Row(
                children: [
                  Expanded(child: Text(title, style: settingsTitleStyle(context))),
                  const SizedBox(width: 12),
                  Text(
                    label(v),
                    style: AppType.tabular(theme.textTheme.bodyMedium!.copyWith(color: scheme.onSurfaceVariant)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Semantics(
              label: title,
              child: Slider(
                value: v,
                // No inset for the thumb's halo: the track ends where the text does.
                padding: EdgeInsets.zero,
                activeColor: scheme.onSurfaceVariant,
                inactiveColor: scheme.onSurface.withValues(alpha: 0.1),
                // What the value is, not the step it would land on: a saved 37% reads 37%.
                semanticFormatterCallback: label,
                onChanged: (raw) {
                  final next = _snap(raw);
                  if (next == _snap(v)) return;
                  Feel.detent();
                  onChanged(next);
                },
                onChangeEnd: (raw) => onChangeEnd(_snap(raw)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 设置里的分段选择行(主题、字号这类二到四选一):放得下就和标题排一行、
/// 控件靠右;放不下(窄屏、系统大字号)就把控件放到标题下面整行显示,
/// 选项不会被挤成竖排。左右内边距与 [SettingsTile] 相同,胶囊右缘与开关轨道对齐。
class SettingsSegmentTile<T> extends StatelessWidget {
  const SettingsSegmentTile({
    super.key,
    this.icon,
    this.tint = 0,
    this.title,
    this.spot,
    this.subtitle,
    this.subtitleAction,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.onReselect,
    this.tinted = true,
  }) : assert(title != null || spot != null);

  final IconData? icon;
  final int tint;

  /// Defaults to [spot]'s title.
  final String? title;
  final SettingSpot? spot;

  /// A line under the control (so the control stays put when it comes and goes).
  final String? subtitle;

  /// Something to tap right after [subtitle]; on the next line when it doesn't fit.
  final Widget? subtitleAction;
  final List<PillSegment<T>> segments;
  final T selected;
  final ValueChanged<T>? onChanged;

  /// See [SegmentedPill.onReselect].
  final ValueChanged<T>? onReselect;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    final titleStyle = settingsTitleStyle(context);
    final icon = this.icon;
    final title = this.title ?? spot!.title(context.l10n);
    const iconWidth = SettingsMetrics.icon + SettingsMetrics.iconGap;
    return anchorSpot(
      spot,
      Padding(
        padding: const EdgeInsets.fromLTRB(SettingsMetrics.inset, 8, SettingsMetrics.inset, 8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final pillWidth = SegmentedPill.naturalWidth(context, [for (final s in segments) s.label]);
            final titlePainter = TextPainter(
              text: TextSpan(text: title, style: titleStyle),
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 1,
              textDirection: TextDirection.ltr,
            )..layout();
            final titleWidth = titlePainter.width;
            titlePainter.dispose();
            final lead = icon == null ? 0.0 : iconWidth;
            final inline = lead + titleWidth + 16 + pillWidth <= constraints.maxWidth;
            final heading = [
              if (icon != null) ...[
                tinted ? SettingsIcon(icon, tint: tint) : SettingsLineIcon(icon),
                const SizedBox(width: SettingsMetrics.iconGap),
              ],
            ];
            final pill = SegmentedPill<T>(
              segments: segments,
              selected: selected,
              onChanged: onChanged,
              onReselect: onReselect,
              expand: !inline,
            );
            final note = switch (subtitle) {
              final sub? => Padding(
                padding: EdgeInsets.only(left: lead, top: 6, bottom: 2),
                child: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      sub,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: DshColors.of(context).textTertiary),
                    ),
                    ?subtitleAction,
                  ],
                ),
              ),
              null => null,
            };
            if (inline) {
              final row = ConstrainedBox(
                constraints: const BoxConstraints(minHeight: SettingsMetrics.rowHeight - 16),
                child: Row(
                  children: [
                    ...heading,
                    Text(title, style: titleStyle),
                    const Spacer(),
                    pill,
                  ],
                ),
              );
              if (note == null) return row;
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [row, note]);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: SettingsMetrics.icon),
                  child: Row(
                    children: [
                      ...heading,
                      Expanded(child: Text(title, style: titleStyle)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: EdgeInsets.only(left: lead),
                  child: pill,
                ),
                const SizedBox(height: 4),
                ?note,
              ],
            );
          },
        ),
      ),
    );
  }
}
