import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/core/android_features.dart';
import 'package:dsh_app/state/phone/phone_state.dart';
import 'package:dsh_app/state/plugins/ask_ai.dart';
import 'package:dsh_app/ui/phone/phone_control_screen.dart';
import 'package:dsh_app/ui/phone/phone_disclosure_sheet.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _methods = MethodChannel('test/phone-first-enable/methods');
const _events = EventChannel('test/phone-first-enable/events');

class _Native {
  _Native({this.mode});
  PhoneConfirmMode? mode;
  bool enabled = false;
  bool canWritePolicy = false;
  final requests = <Map<Object?, Object?>>[];

  Future<Object?> handle(MethodCall call) async {
    switch (call.method) {
      case 'status':
        return {
          'enabled': enabled,
          'a11y': {'enabled': true, 'serviceConnected': true},
          'notifications': true,
        };
      case 'getPolicies':
        return {
          'confirmMode': (mode ?? PhoneConfirmMode.ask).name,
          'denyPackages': ['demo.bank'],
          'confirmEveryWritePackages': ['demo.chat'],
          'unlocks': {'systemPages': false, 'secretFields': false, 'ownApp': false},
        };
      case 'actionLog':
        return [];
      case 'setPolicies':
        if (!canWritePolicy) return false;
        mode = PhoneConfirmMode.parse((call.arguments as Map)['confirmMode']);
        return true;
      case 'setEnabled':
        final args = (call.arguments as Map).cast<Object?, Object?>();
        requests.add(args);
        enabled = args['enabled'] == true;
        if (enabled && args['useRoutineDefault'] == true) mode ??= PhoneConfirmMode.always;
        return true;
    }
    return null;
  }
}

Future<ProviderContainer> _render(
  WidgetTester tester,
  _Native native, {
  Map<String, Object> preferences = const {},
}) async {
  SharedPreferences.setMockInitialValues(preferences);
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_methods, native.handle);
  messenger.setMockMethodCallHandler(const MethodChannel('test/phone-first-enable/events'), (_) async => null);
  addTearDown(() {
    messenger.setMockMethodCallHandler(_methods, null);
    messenger.setMockMethodCallHandler(const MethodChannel('test/phone-first-enable/events'), null);
  });
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        operatingSystemProvider.overrideWithValue('android'),
        phoneChannelProvider.overrideWithValue(PhoneChannel(methods: _methods, events: _events)),
        phoneBlockerProvider.overrideWithValue(null),
        askAiAvailableProvider.overrideWithValue(false),
        localRuntimeProvider.overrideWithBuild((_, _) => const LocalRuntimeState(loaded: true)),
      ],
      child: MaterialApp(theme: buildLightTheme(), home: const PhoneControlScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(PhoneControlScreen)));
}

Future<void> _toggle(WidgetTester tester) async {
  await tester.tap(find.byType(Switch).first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('master switch initializes routine mode only after explicit agreement', (tester) async {
    final native = _Native();
    final container = await _render(tester, native);
    final controller = container.read(phoneProvider.notifier);
    expect((await controller.setEnabled(true)).ok, isFalse);
    await _toggle(tester);
    expect(find.byType(PhoneDisclosureSheet), findsOneWidget);
    expect(native.requests, isEmpty);
    await tester.tap(find.text(appL10n.phoneDisclosureNotNow));
    await tester.pumpAndSettle();
    expect(native.requests, isEmpty);

    await _toggle(tester);
    expect(find.text(appL10n.phoneDisclosureIntro), findsOneWidget);
    await tester.tap(find.text(appL10n.phoneDisclosureAgreeEnable));
    await tester.pumpAndSettle();
    expect(find.byType(PhoneDisclosureSheet), findsNothing);
    expect(native.requests, [
      {'enabled': true, 'useRoutineDefault': true},
    ]);
    final policies = container.read(phoneProvider).policies!;
    expect(policies.confirmMode, PhoneConfirmMode.always);
    expect(policies.denyPackages, ['demo.bank']);
    expect(policies.confirmEveryWritePackages, ['demo.chat']);
    expect(policies.unlocks, isEmpty);
    expect((await SharedPreferences.getInstance()).getBool(PhoneController.routineDisclosureKey), isTrue);
  });

  for (final mode in [PhoneConfirmMode.ask, PhoneConfirmMode.task]) {
    testWidgets('upgrades preserve ${mode.name} without granting routine mode', (tester) async {
      final native = _Native(mode: mode);
      final container = await _render(tester, native, preferences: {PhoneController.disclosureKey: true});
      await _toggle(tester);
      expect(find.byType(PhoneDisclosureSheet), findsNothing);
      expect(native.requests, [
        {'enabled': true},
      ]);
      expect(container.read(phoneProvider).policies!.confirmMode, mode);
    });
  }

  testWidgets('a pending explicit choice must land before enabling', (tester) async {
    final native = _Native();
    final container = await _render(
      tester,
      native,
      preferences: {PhoneController.routineDisclosureKey: true, PhoneController.confirmPendingKey: 'ask'},
    );
    await _toggle(tester);
    expect(native.requests, isEmpty);
    expect(find.text(appL10n.phoneEnableFailed), findsOneWidget);
    native.canWritePolicy = true;
    await _toggle(tester);
    expect(native.requests, [
      {'enabled': true},
    ]);
    expect(container.read(phoneProvider).policies!.confirmMode, PhoneConfirmMode.ask);
  });

  testWidgets('v2 consent already given in permission setup is reused after restart', (tester) async {
    final native = _Native();
    final container = await _render(tester, native, preferences: {PhoneController.routineDisclosureKey: true});
    await _toggle(tester);
    expect(find.byType(PhoneDisclosureSheet), findsNothing);
    expect(native.requests, [
      {'enabled': true, 'useRoutineDefault': true},
    ]);
    expect(container.read(phoneProvider).policies!.confirmMode, PhoneConfirmMode.always);
  });
}
