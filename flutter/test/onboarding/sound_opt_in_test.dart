import 'package:dsh_app/feel/feel.dart';
import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/state/core/android_features.dart';
import 'package:dsh_app/ui/onboarding/appearance_step.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const channel = MethodChannel('dsh/feel');
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  final calls = <MethodCall>[];
  Iterable<Object?> events(String method) => calls.where((c) => c.method == method).map((c) => c.arguments);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'probe') return {'sounds': true, 'haptics': true, 'motor': 'tuned'};
      return null;
    });
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    Feel.debugReset();
  });

  testWidgets('a fresh launch and first-run interactions are silent, including during warmup', (tester) async {
    expect(Feel.prefs.value.sounds, isFalse);
    expect(Feel.prefs.value.launchSound, isFalse);
    await Future.wait([Feel.load(deferRest: true), Feel.launch()]);
    await Feel.loadRestSounds();
    Feel.toggle(true);
    Feel.finished();
    await tester.pump();
    expect(events('load'), isEmpty);
    expect(events('play'), isEmpty);
    expect(events('haptic'), containsAll(['on', 'success']));
  });

  Future<void> render(WidgetTester tester, VoidCallback onDone, {Size size = const Size(360, 720)}) async {
    Feel.debugReset(native: true);
    await Feel.load();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [operatingSystemProvider.overrideWithValue('android')],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: AppearanceStepPage(onDone: onDone),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('continuing without opt-in keeps a small phone silent at large text sizes', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.8;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    var done = false;
    await render(tester, () => done = true, size: const Size(320, 640));
    expect(find.text(appL10n.feelSounds), findsOneWidget);
    final next = find.text(appL10n.commonContinue);
    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(done, isTrue);
    Feel.finished();
    await tester.pump();
    expect(Feel.prefs.value.sounds, isFalse);
    expect(events('play'), isEmpty);
  });

  testWidgets('appearance opt-in persists, never previews or enables the launch chime', (tester) async {
    await render(tester, () {});
    final tile = find.byKey(const ValueKey('setup-ui-sounds'));
    final control = find.descendant(of: tile, matching: find.byType(Switch));
    expect(tester.widget<Switch>(control).value, isFalse);
    await tester.ensureVisible(tile);
    await tester.tap(find.text(appL10n.feelSounds));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(control).value, isTrue);
    Feel.debugReset(native: true);
    await Feel.load();
    await Feel.launch();
    await tester.pumpAndSettle();
    expect(Feel.prefs.value.sounds, isTrue);
    expect(Feel.prefs.value.launchSound, isFalse);
    expect(events('play'), isEmpty);
    Feel.cue(Cue.send);
    await tester.tap(control);
    await tester.pumpAndSettle();
    Feel.debugReset(native: true);
    await Feel.load();
    Feel.finished();
    await tester.pumpAndSettle();
    expect(Feel.prefs.value.sounds, isFalse);
    expect(Feel.prefs.value.haptics, isTrue);
    expect(events('play'), ['send']);
  });

  testWidgets('an existing launch sound opt-in and disabled haptics survive an update', (tester) async {
    SharedPreferences.setMockInitialValues({'feel.sounds': true, 'feel.launch_sound': true, 'feel.haptics': false});
    Feel.debugReset(native: true);
    await Feel.load();
    await Feel.launch();
    await tester.pump();
    expect(events('play'), ['launch']);
    expect(events('haptic'), isEmpty);
  });
}
