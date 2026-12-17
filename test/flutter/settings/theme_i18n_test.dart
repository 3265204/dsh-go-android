import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/themes/theme_library.dart';
import 'package:dsh_app/ui/settings/appearance/theme_import_problem.dart';
import 'package:dsh_app/ui/settings/appearance/theme_studio_controls.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('theme import messages omit missing details and preserve filenames', () {
    final en = lookupL10n(AppLocale.en);
    final zh = lookupL10n(AppLocale.zhCN);
    const missing = ThemeImportException(ThemeImportProblem.missingAsset);
    const invalid = ThemeImportException(ThemeImportProblem.badAsset, '');
    const named = ThemeImportException(ThemeImportProblem.missingAsset, '背景.png');
    for (final l10n in [en, zh]) {
      expect(themeImportProblemText(missing, l10n), l10n.themePackMissingAssets);
      expect(themeImportProblemText(invalid, l10n), l10n.themePackInvalidAssets);
      expect(themeImportProblemText(named, l10n), contains('背景.png'));
    }
    expect(en.themePackCurrentValue('Default', '3'), 'Default, currently 3');
    expect(zh.themePackCurrentValue('默认', '3'), '默认，当前值为 3');
    expect(en.themePackListSeparator, ', ');
    expect(zh.themePackListSeparator, '、');
  });

  testWidgets('asset controls follow the widget locale without a global locale change', (tester) async {
    Future<void> show(Locale locale, String title) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: AppLocale.supported,
          localizationsDelegates: L10n.localizationsDelegates,
          home: Scaffold(
            body: StudioAssetRow(
              title: title,
              pickLabel: title,
              fileName: 'bg.png',
              missing: true,
              onPick: () {},
              onClear: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show(AppLocale.en, 'Image');
    expect(find.text('Image: bg.png'), findsOneWidget);
    expect(find.text('Clear'), findsOneWidget);
    expect(find.textContaining('File not found: bg.png'), findsOneWidget);
    await show(AppLocale.zhCN, '背景图');
    expect(find.text('背景图：bg.png'), findsOneWidget);
    expect(find.text('清除'), findsOneWidget);
    expect(find.textContaining('找不到文件 bg.png'), findsOneWidget);
    expect(find.text('Clear'), findsNothing);
  });
}
