import 'package:dsh_app/app.dart';
import 'package:dsh_app/state/settings/appearance_state.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:dsh_app/ui/theme/theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const key = 'appearance.phone_prompt_palette';

  List<Color> read(SharedPreferences prefs) {
    final value = prefs.getString(key)!;
    expect(value.length, 32);
    return [for (var i = 0; i < 32; i += 8) Color(int.parse(value.substring(i, i + 8), radix: 16))];
  }

  testWidgets('native consent follows final app colours and ignores a temporary preview', (tester) async {
    SharedPreferences.setMockInitialValues({'appearance.accent_source': 'preset'});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(const ProviderScope(child: DshApp(home: Scaffold())));
    await tester.pumpAndSettle();
    final scope = ProviderScope.containerOf(tester.element(find.byType(DshApp)), listen: false);
    final initial = read(prefs);
    await scope.read(appearanceProvider.notifier).selectCustom(0xff63951a);
    await scope.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
    await tester.pumpAndSettle();
    final theme = Theme.of(tester.element(find.byType(Scaffold)));
    expect(theme.brightness, Brightness.dark);
    final palette = read(prefs);
    expect(palette, isNot(initial));
    expect(palette, [
      theme.dialogTheme.backgroundColor,
      theme.colorScheme.onSurface,
      theme.colorScheme.primary,
      theme.colorScheme.onPrimary,
    ]);
    expect(palette[2], isNot(scope.read(accentProvider).seed));

    final preview = scope.read(themePreviewOverrideProvider.notifier);
    preview.startThemePreview(pack: ThemePack.paper);
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.byType(Scaffold))).colorScheme.primary, isNot(palette[2]));
    expect(read(prefs), palette);
    preview.clearThemePreview();
    await scope.read(settingsProvider.notifier).setThemeMode(ThemeMode.light);
    await tester.pumpAndSettle();
    expect(read(prefs)[2], Theme.of(tester.element(find.byType(Scaffold))).colorScheme.primary);
    expect(read(prefs)[2], isNot(palette[2]));
  });

  test('custom transparency is composed over app surfaces, never over other apps', () async {
    SharedPreferences.setMockInitialValues({});
    final theme = buildLightTheme();
    const translucent = Color(0x80000000);
    await publishPromptPalette(
      theme.copyWith(
        dialogTheme: theme.dialogTheme.copyWith(backgroundColor: translucent),
        colorScheme: theme.colorScheme.copyWith(surface: Colors.white, primary: translucent),
      ),
    );
    final palette = read(await SharedPreferences.getInstance());
    expect(palette.every((color) => color.a == 1), isTrue);
    expect(palette[0], Color.alphaBlend(translucent, Colors.white));
    expect(palette[2].toARGB32(), Color.alphaBlend(translucent, palette[0]).toARGB32());
  });
}
