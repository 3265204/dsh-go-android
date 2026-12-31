import 'dart:ui' as ui;

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/state/settings/app_icon_state.dart';
import 'package:dsh_app/ui/settings/appearance/app_icon_picker.dart';
import 'package:dsh_app/ui/settings/appearance/appearance_page.dart';
import 'package:dsh_app/ui/shell/brand_glyph.g.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Launcher extends LauncherIconChannel {
  final selections = <AppIcon>[];

  @override
  Future<AppIconState> state() async => const AppIconState(current: AppIcon.frost);

  @override
  Future<AppIcon> set(AppIcon icon) async {
    selections.add(icon);
    return icon;
  }
}

void main() {
  for (final locale in AppLocale.supported) {
    testWidgets('previews use the widget locale and keep the saved choices at 320 dp ($locale)', (tester) async {
      final launcher = _Launcher();
      final l10n = lookupL10n(locale);
      SharedPreferences.setMockInitialValues({'appearance.accent_source': 'preset', 'appearance.preset': 'dusk'});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [launcherIconChannelProvider.overrideWithValue(launcher)],
          child: MaterialApp(
            locale: locale,
            supportedLocales: AppLocale.supported,
            localizationsDelegates: L10n.localizationsDelegates,
            theme: buildDarkTheme(),
            home: const Scaffold(
              body: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(2)),
                child: SizedBox(width: 320, child: Column(children: [PalettePicker(), AppIconPicker()])),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(Text), findsNothing);
      for (final icon in AppIcon.values) {
        final name = icon.labelFor(l10n);
        final option = tester.getSemantics(find.bySemanticsLabel(name));
        expect(option.flagsCollection.isSelected, icon == AppIcon.frost ? ui.Tristate.isTrue : ui.Tristate.isFalse);
        expect(option.getSemanticsData().hasAction(ui.SemanticsAction.tap), isTrue);
      }
      final purple = find.bySemanticsLabel(l10n.pluginsColorLabel(l10n.phoneAccentDusk));
      expect(tester.getSemantics(purple).flagsCollection.isSelected, ui.Tristate.isTrue);
      final otherColor = find.bySemanticsLabel(l10n.pluginsColorLabel(l10n.phoneAccentDaiqing));
      await tester.longPress(otherColor);
      await tester.pumpAndSettle();
      expect(find.text(l10n.phoneAccentDaiqing, findRichText: true), findsOneWidget);
      expect((await SharedPreferences.getInstance()).getString('appearance.preset'), 'dusk');
      final system = find.byKey(const ValueKey('app-icon-mist'));
      await tester.longPress(system);
      await tester.pumpAndSettle();
      expect(find.text(l10n.stateIconMist, findRichText: true), findsOneWidget);
      expect(launcher.selections, isEmpty);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      await tester.tap(system);
      await tester.pumpAndSettle();
      expect(launcher.selections, [AppIcon.mist]);
      expect(
        tester.getSemantics(find.bySemanticsLabel(l10n.stateIconMist)).flagsCollection.isSelected,
        ui.Tristate.isTrue,
      );
      await tester.tap(otherColor);
      await tester.pumpAndSettle();
      expect((await SharedPreferences.getInstance()).getString('appearance.preset'), 'daiqing');
    });
  }

  testWidgets('the system preview shows light and dark even when Android is dark', (tester) async {
    final boundary = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: MediaQuery(
            data: const MediaQueryData(platformBrightness: Brightness.dark),
            child: RepaintBoundary(key: boundary, child: const AppIconPreview(AppIcon.mist)),
          ),
        ),
      ),
    );
    final image = (boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImageSync();
    addTearDown(image.dispose);
    final pixels = await tester.runAsync(() => image.toByteData());
    int rgb(int x) => pixels!.getUint32((image.width * 7 + x) * 4) >> 8;
    expect(rgb(22), BrandGlyph.lightTile.toARGB32() & 0xffffff);
    expect(rgb(image.width - 22), BrandGlyph.darkTile.toARGB32() & 0xffffff);
  });
}
