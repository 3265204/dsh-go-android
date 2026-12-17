import '../../../l10n/l10n.dart';
import '../../../themes/theme_library.dart';

/// Shared by the theme pack list and editor; neither needs to import the other.
String themeImportProblemText(ThemeImportException error, L10n l10n) {
  final detail = error.detail;
  return switch (error.problem) {
    ThemeImportProblem.notAZip => l10n.themePackNotAZip,
    ThemeImportProblem.noPack => l10n.themePackNoManifest,
    ThemeImportProblem.badPack => l10n.themePackInvalidManifest(detail ?? 'schema'),
    ThemeImportProblem.missingAsset => detail == null || detail.isEmpty
        ? l10n.themePackMissingAssets
        : l10n.themePackMissingAsset(detail),
    ThemeImportProblem.badAsset => detail == null || detail.isEmpty
        ? l10n.themePackInvalidAssets
        : l10n.themePackInvalidAsset(detail),
    ThemeImportProblem.tooLarge => l10n.themePackTooLarge,
    ThemeImportProblem.storage => l10n.themePackStorageError,
  };
}
