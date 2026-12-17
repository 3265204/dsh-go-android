import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';
import './index/spot_anchor.dart';
import './index/spots.dart';
import './settings_metrics.dart';

/// A full-bleed settings section in the One UI / Material "dot, line, plane"
/// style: a primary section title, flat rows, and inset hairline separators.
/// No card container and no rounded corners.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    this.title,
    required this.children,
    this.footer,
    this.margin = kSettingsGroupMargin,
    this.spot,
  }) : _retainRows = null;

  /// For the fixed sections on the settings hub. A group of expensive rows
  /// shouldn't be built in a single scroll frame, or rebuilt on every pass.
  const SettingsSection.sliver({super.key, required this.title, required this.children, bool this._retainRows = true})
    : spot = null,
      footer = null,
      margin = kSettingsGroupMargin;

  final bool? _retainRows;

  final String? title;
  final List<Widget> children;

  /// Highlight all rows together when navigating from a search result.
  final SettingSpot? spot;

  final Widget? footer;
  final EdgeInsetsGeometry margin;

  static TextStyle? titleStyle(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.titleSmall?.copyWith(
      color: theme.colorScheme.primary,
      fontSize: 13,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.3,
    );
  }

  static const footerGap = 8.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final divider = Divider(
      height: 1,
      thickness: 0.5,
      color: scheme.outlineVariant.withValues(alpha: 0.65),
      indent: SettingsMetrics.inset,
      endIndent: SettingsMetrics.inset,
    );
    final heading = title == null
        ? null
        : Padding(
            padding: const EdgeInsets.fromLTRB(SettingsMetrics.inset, 4, SettingsMetrics.inset, 8),
            child: Semantics(header: true, child: Text(title!, style: titleStyle(context))),
          );
    if (_retainRows case final keepAlive?) {
      return SliverPadding(
        padding: margin,
        sliver: SliverList.list(
          addAutomaticKeepAlives: false,
          addRepaintBoundaries: false,
          addSemanticIndexes: false,
          children: [
            if (heading != null) RepaintBoundary(child: heading),
            for (final (index, child) in children.indexed)
              KeepAlive(
                keepAlive: keepAlive,
                key: child.key,
                child: RepaintBoundary(
                  child: Material(
                    color: scheme.surface,
                    child: index == 0
                        ? child
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [divider, child],
                          ),
                  ),
                ),
              ),
          ],
        ),
      );
    }
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, child) in children.indexed) ...[if (index > 0) divider, child],
      ],
    );
    return Padding(
      padding: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ?heading,
          Material(color: scheme.surface, child: anchorSpot(spot, column)),
          if (footer case final footer?)
            Padding(
              padding: const EdgeInsets.fromLTRB(SettingsMetrics.inset, footerGap, SettingsMetrics.inset, 0),
              child: DefaultTextStyle.merge(
                style: theme.textTheme.bodySmall?.copyWith(color: DshColors.of(context).textTertiary, height: 1.55),
                child: footer,
              ),
            ),
        ],
      ),
    );
  }
}
