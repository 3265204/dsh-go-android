import 'dart:convert';

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/core/android_features.dart';
import 'package:dsh_app/state/phone/access_state.dart';
import 'package:dsh_app/state/phone/phone_state.dart';
import 'package:dsh_app/ui/onboarding/access_step.dart';
import 'package:dsh_app/ui/phone/dnd_mode_page.dart';
import 'package:dsh_app/ui/phone/phone_disclosure_sheet.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Driver implements AccessDriver {
  _Driver(this.accessibility);
  bool accessibility;
  @override
  Future<AccessReadings> read() async => AccessReadings(accessibility: accessibility, sdk: 35);
  @override
  Future<bool> open(AccessItem item, {bool again = false}) async {
    expect(item, AccessItem.accessibility);
    expect(accessibility, isFalse);
    return accessibility = true;
  }

  @override
  Future<bool> openAppInfo() async => throw StateError('Unexpected app info request');
}

class _Phone extends PhoneController {
  _Phone(this.bg, {this.disclosed = true});
  final bool disclosed;
  PhoneBackgroundStatus bg;
  final calls = <String>[];
  bool grant = false;
  bool allowPhone = true;
  bool enabled = false;

  PhoneStatus _status(bool enabled) =>
      PhoneStatus(enabled: enabled, a11y: const PhoneA11yStatus(enabled: true, serviceConnected: true), background: bg);

  @override
  PhoneState build() => PhoneState(loaded: true, disclosureAccepted: disclosed, status: _status(enabled));

  @override
  Future<bool> chooseConfirmMode(PhoneConfirmMode mode) async {
    calls.add(mode.name);
    return true;
  }

  @override
  Future<bool> openAccessibilitySettings() async {
    calls.add('open:accessibility');
    return true;
  }

  @override
  Future<PhoneToggleResult> setEnabled(bool enabled) async {
    calls.add('enable:$enabled');
    state = state.copyWith(status: _status(allowPhone && enabled));
    return PhoneToggleResult(ok: allowPhone);
  }

  @override
  Future<bool> requestPrivilegedPermission(PhonePrivilegedMode mode) async {
    calls.add('grant:${mode.name}');
    if (!grant) return false;
    bg = const PhoneBackgroundStatus(
      androidOk: true,
      shizuku: ShizukuStatus(installed: true, running: true, granted: true),
    );
    state = state.copyWith(status: _status(true));
    return true;
  }

  @override
  Future<PhoneResult> setPrivilegedMode(PhonePrivilegedMode mode) async {
    calls.add('use:${mode.name}');
    bg = PhoneBackgroundStatus(androidOk: true, shizuku: bg.shizuku, mode: PhoneBackgroundMode.shizuku, ready: true);
    state = state.copyWith(status: _status(true));
    return const PhoneResult(true);
  }
}

class _AccessibilityChannel extends PhoneChannel {
  PhoneA11yStatus? reading;

  @override
  Future<PhoneA11yStatus?> readAccessibilityStatus() async => reading;
}

void main() {
  const running = PhoneBackgroundStatus(androidOk: true, shizuku: ShizukuStatus(installed: true, running: true));
  late bool finished;
  late _Phone phone;
  PhoneConfirmMode? resumedMode;
  late _AccessibilityChannel accessibility;
  Finder key(String name) => find.byKey(ValueKey(name));
  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  Future<void> render(
    WidgetTester tester, {
    PhoneBackgroundStatus bg = running,
    bool allowPhone = true,
    bool resume = false,
    bool granted = true,
    bool disclosed = true,
    PhoneConfirmMode? legacyMode,
  }) async {
    finished = false;
    accessibility = _AccessibilityChannel();
    resumedMode = legacyMode;
    phone = _Phone(bg, disclosed: disclosed)
      ..allowPhone = allowPhone
      ..enabled = resume;
    if (!resume) {
      SharedPreferences.setMockInitialValues({
        AccessSetupController.prefsKey: jsonEncode({
          'features': ['phone'],
          'reviewAll': true,
          if (legacyMode != null) 'phoneMode': legacyMode.name,
          'skipped': ['notifications'],
        }),
      });
    }
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          operatingSystemProvider.overrideWithValue('android'),
          phoneProvider.overrideWith(() => phone),
          phoneChannelProvider.overrideWithValue(accessibility),
          phoneBlockerProvider.overrideWithValue(null),
          localRuntimeProvider.overrideWithBuild((_, _) => const LocalRuntimeState(loaded: true)),
          accessDriverProvider.overrideWithValue(_Driver(granted)),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: AccessStepPage(onDone: () => finished = true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(key(resume ? 'access-step-dnd' : 'access-step-accessibility'), findsOneWidget);
  }

  Future<void> approve(WidgetTester tester, {bool granted = true}) async {
    await tap(tester, granted ? find.text(appL10n.accessUseExisting) : key('access-primary'));
    if (!phone.disclosed) {
      expect(find.byType(PhoneDisclosureSheet), findsOneWidget);
      await tap(tester, find.text(appL10n.phoneDisclosureAgreeContinue));
      expect(find.byType(PhoneDisclosureSheet), findsNothing);
      expect(find.text(appL10n.phoneConfirmAsk), findsNothing);
    }
    if (!granted) {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
    }
    await tap(tester, key('access-primary'));
    expect(key('access-summary-card'), findsOneWidget);
    expect(phone.calls, isEmpty);
    await tap(tester, key('access-summary-done'));
    expect(phone.calls, [if (resumedMode case final mode?) mode.name, 'enable:true']);
  }

  testWidgets('permission review, Shizuku grant and background mode are separate choices', (tester) async {
    await render(tester);
    await approve(tester);
    expect(finished, isFalse);
    expect(key('access-step-dnd'), findsOneWidget);
    expect(find.byType(PhoneDndPage), findsNothing);
    await back(tester);
    expect(key('access-summary-card'), findsOneWidget);
    await tap(tester, key('access-summary-done'));
    await tap(tester, find.text(appL10n.accessDndSetUp));
    expect(find.byType(PhoneDndPage), findsOneWidget);
    expect(phone.calls, ['enable:true']);
    await tap(tester, find.text(appL10n.phoneDndGrantShizuku));
    expect(phone.calls.last, 'grant:shizuku');
    expect(find.text(appL10n.phoneDndShizukuPermissionFailed), findsOneWidget);
    phone.grant = true;
    await tap(tester, find.text(appL10n.phoneDndGrantShizuku));
    expect(phone.calls, ['enable:true', 'grant:shizuku', 'grant:shizuku']);
    await tap(tester, find.text(appL10n.phoneDndEnableWith('shizuku')));
    expect(phone.calls.last, 'use:shizuku');
    await back(tester);
    expect(finished, isFalse);
    await tap(tester, key('access-primary'));
    expect(finished, isTrue);
  });

  testWidgets('an explicit confirmation mode from older setup is kept on resume', (tester) async {
    await render(tester, legacyMode: PhoneConfirmMode.ask);
    await approve(tester);
    expect(phone.calls, ['ask', 'enable:true']);
  });

  testWidgets('a new grant survives process restart without repeating consent or opening Shizuku', (tester) async {
    await render(tester, granted: false, disclosed: false);
    await approve(tester, granted: false);
    await tap(tester, key('access-primary'));
    expect(find.byType(PhoneDndPage), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await render(tester, resume: true);
    expect(find.byType(PhoneDndPage), findsNothing);
    await tap(tester, key('access-secondary-0'));
    expect(finished, isTrue);
    expect(phone.calls, isEmpty);
    expect((await SharedPreferences.getInstance()).containsKey(AccessSetupController.prefsKey), isFalse);
  });

  testWidgets(
    'a failed Shizuku grant and then a disconnected accessibility service can be repaired without regranting',
    (tester) async {
      await render(tester);
      await approve(tester);
      await tap(tester, key('access-primary'));
      await tap(tester, find.text(appL10n.phoneDndGrantShizuku));
      expect(phone.calls, ['enable:true', 'grant:shizuku']);

      // The combined status is still stale while the accessibility-only
      // reading distinguishes an enabled switch from a disconnected service.
      accessibility.reading = const PhoneA11yStatus(enabled: true);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text(appL10n.phoneA11yRepairReconnect), findsOneWidget);

      await back(tester);
      expect(find.text(appL10n.phoneA11yRepairReconnect), findsOneWidget);
      await tap(tester, find.text(appL10n.phoneRestrictedOpenAccessibility));
      expect(phone.calls, ['enable:true', 'grant:shizuku', 'open:accessibility']);

      accessibility.reading = const PhoneA11yStatus(enabled: true, serviceConnected: true);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text(appL10n.accessDndSetUp), findsOneWidget);
      expect(find.byType(PhoneDndPage), findsNothing);
      expect(phone.calls, ['enable:true', 'grant:shizuku', 'open:accessibility']);
    },
  );

  testWidgets('missing Shizuku has instructions; skip never asks, selects or changes phone control', (tester) async {
    await render(tester, bg: const PhoneBackgroundStatus(androidOk: true));
    await approve(tester);
    await tap(tester, key('access-primary'));
    expect(find.text(appL10n.phoneDndInstallShizuku), findsOneWidget);
    await back(tester);
    await tap(tester, key('access-secondary-0'));
    expect(finished, isTrue);
    expect(phone.calls, ['enable:true']);
  });

  testWidgets('skipping an existing accessibility grant does not offer non-disruptive mode', (tester) async {
    await render(tester);
    await tap(tester, key('access-secondary-0'));
    await tap(tester, key('access-summary-done'));
    expect(finished, isTrue);
    expect(phone.calls, isEmpty);
  });

  for (final (reason, bg, enable) in [
    ('unsupported Android', const PhoneBackgroundStatus(), true),
    ('phone control failed', running, false),
    ('already selected', const PhoneBackgroundStatus(androidOk: true, mode: PhoneBackgroundMode.adb), true),
  ]) {
    testWidgets('non-disruptive setup omitted: $reason', (tester) async {
      await render(tester, bg: bg, allowPhone: enable);
      await approve(tester);
      expect(finished, isTrue);
      expect(key('access-step-dnd'), findsNothing);
    });
  }
}
