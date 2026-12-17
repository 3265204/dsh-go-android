import 'package:material_ui/material_ui.dart';

import '../common/overview_card.dart' show OverviewChevron;
import '../theme/design_tokens.dart';

// SPDX-FileCopyrightText: 2026 CikeSeven
// SPDX-License-Identifier: MIT
// See THIRD_PARTY_NOTICES.md.

const kSettingsGroupMargin = EdgeInsets.only(bottom: MaterialTokens.spaceXl);

/// Shared geometry for full-width settings rows, not inset list cards.
abstract final class SettingsMetrics {
  static const inset = MaterialTokens.spaceXxl;

  /// Right padding of a row ending in a switch or chevron: the switch's track
  /// sits 4 inside its box, the chevron is nudged out by
  /// [OverviewChevron.nudge] — both end at [inset].
  static const trailingPad = inset - 4;
  static const icon = 36.0;
  static const iconGlyph = 20.0;

  /// Line icon on secondary pages (no tinted disc), centred in the [icon] slot.
  static const lineGlyph = 20.0;
  static const iconGap = 14.0;

  /// Where titles start in rows with an icon.
  static const textStart = inset + icon + iconGap;
  static const rowHeight = 56.0;
  static const rowHeightTwoLine = 68.0;
}

TextStyle? settingsTitleStyle(BuildContext context) =>
    Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w500, height: 1.35);
