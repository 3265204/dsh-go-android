part of './theme_pack.dart';

const userThemePrefix = 'user-';

bool isUserThemeId(String id) => id.startsWith(userThemePrefix);

/// Maps a public theme ID to its local storage folder ID without collisions
/// (e.g. `ink` -> `user-ink`, `user-ink` -> `user-user-ink`).
String userThemeIdFor(String publicId) => '$userThemePrefix$publicId';

/// Inverse of [userThemeIdFor] for a local storage folder ID.
String publicThemeIdFor(String localId) => isUserThemeId(localId) ? localId.substring(userThemePrefix.length) : localId;

final _themeIdPattern = RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$');
final _hexColorPattern = RegExp(r'^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$');
final _assetNamePattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,79}$');

bool isValidThemeId(Object? value) => value is String && value.length <= 40 && _themeIdPattern.hasMatch(value);

bool isSafeThemeAssetName(Object? value, List<String> allowedExtensions) {
  if (value is! String || value.isEmpty || value.length > 80) return false;
  if (!_assetNamePattern.hasMatch(value) || value.contains('..')) return false;
  final lower = value.toLowerCase();
  return allowedExtensions.any((ext) => lower.endsWith(ext));
}

int? parseThemeHexColor(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  if (!_hexColorPattern.hasMatch(trimmed)) return null;
  final hex = trimmed.substring(1);
  final parsed = int.tryParse(hex, radix: 16);
  if (parsed == null) return null;
  return hex.length == 6 ? (0xFF000000 | parsed) : parsed;
}

String formatThemeHexColor(int argb, {bool includeAlpha = false}) {
  final masked = argb & 0xFFFFFFFF;
  if (!includeAlpha && (masked >> 24) == 0xFF) {
    return '#${(masked & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }
  return '#${masked.toRadixString(16).padLeft(8, '0').toUpperCase()}';
}

enum ThemeSurfacePreset { paper, flat, outlined, elevated }

enum ThemeBackdropPattern { none, dots, grid, lines, diagonal, grain, cross, waves }

enum ThemeBackdropGradient { vertical, diagonal, horizontal, radial }

enum ThemeGlowLayout { corners, top, bottom, center }

enum ThemeBackdropAlign { center, top, bottom }

enum ThemeCornerStyle { round, bevel }

enum ThemeBubbleCorners { uniform, tail, leaf }

enum ThemeHeaderStyle { surface, ghost, outlined, minimal }

enum ThemeHeaderTitleFont { ui, heading, code }

enum ThemeComposerStyle { surface, solidPaper, outlined }

enum ThemeSendButtonStyle { primary, ink, tonal, outlined }

enum ThemeSendButtonShape { circle, rounded, square }

enum ThemeUserBubbleStyle { soft, outlined, accent, minimal, gradient }

enum ThemeAssistantStyle { plain, card, leftRule, quote, softCard }

enum ThemeSuggestionCardStyle { soft, paper, outlined, minimal }

enum ThemeCodeBlockStyle { well, outlined, card }

enum ThemeCodeHeaderStyle { bar, plain }

enum ThemeTurnDivider { none, hairline, dashed, dots, fade }

enum ThemeHeadingStyle { plain, accent, underline, marker }

enum ThemeBulletStyle { dot, dash, diamond, arrow, square }

enum ThemeEmptyLayout { centered, editorial, compact }

enum ThemeHeroStyle { whale, badge, customImage, hidden, glyph, seal }

enum ThemeSuggestionsDisplay { expanded, collapsible, grid }

bool _nonBlankText(Object? value, int maxRunes) =>
    value is String &&
    value.trim().isNotEmpty &&
    value.runes.length <= maxRunes &&
    !value.runes.any((r) => r < 32 || (r >= 0xD800 && r <= 0xDFFF));

/// Image formats a pack may bundle. The archive validator also requires each
/// file's header to match its extension.
const themeImageExtensions = ['.png', '.webp', '.gif'];

String? _imageAsset(Object? value, String path) {
  if (value == null) return null;
  if (!isSafeThemeAssetName(value, themeImageExtensions)) {
    throw FormatException('$path must be a local .png, .webp or .gif filename');
  }
  return value as String;
}

