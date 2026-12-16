import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/state/account/account_state.dart';
import 'package:dsh_app/ui/access/access_widgets.dart';
import 'package:dsh_app/ui/onboarding/connect_page.dart';
import 'package:dsh_app/ui/phone/restricted_settings_guide.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('next and system settings actions use the same button height and centered labels', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AccessActions(primary: 'Continue', onPrimary: () {}, secondary: const []),
                RestrictedSettingsGuide(rom: RomFamily.stock, suggestAppInfo: true, onOpen: (_) {}),
              ],
            ),
          ),
        ),
      ),
    );
    final actions = [
      find.descendant(of: find.byType(AccessActions), matching: find.byType(FilledButton)),
      find.descendant(of: find.byType(RestrictedSettingsGuide), matching: find.byType(FilledButton)),
      find.descendant(of: find.byType(RestrictedSettingsGuide), matching: find.byType(OutlinedButton)),
    ];
    final expected = tester.getSize(actions.first).height;
    expect(expected, greaterThanOrEqualTo(48));
    for (final action in actions) {
      expect(tester.getSize(action).height, expected);
      final text = tester.widget<Text>(find.descendant(of: action, matching: find.byType(Text)));
      expect(text.textAlign, TextAlign.center);
    }
  });

  testWidgets('wrapped provider action is centered on each line at 320dp and 180% text', (tester) async {
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [accountEngineStarterProvider.overrideWithValue(() async {})],
        child: MaterialApp(
          theme: buildLightTheme(),
          locale: const Locale('en'),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.8)),
            child: child!,
          ),
          home: ConnectPage(onDone: () {}),
        ),
      ),
    );
    await tester.pump();
    final label = find.text('Other providers');
    await tester.ensureVisible(label);
    final button = find.ancestor(of: label, matching: find.byType(TextButton));
    final paragraph = tester.renderObject<RenderParagraph>(label);
    final boxes = paragraph.getBoxesForSelection(const TextSelection(baseOffset: 0, extentOffset: 15));
    expect(boxes.length, greaterThan(1));
    for (final box in boxes) {
      final center = paragraph.localToGlobal(Offset((box.left + box.right) / 2, 0)).dx;
      expect(center, closeTo(tester.getCenter(button).dx, 1));
    }
  });
}
