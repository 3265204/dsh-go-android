import 'dart:convert';

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/runtime/local_footprint.dart';
import 'package:dsh_app/state/phone/access_state.dart';
import 'package:dsh_app/ui/access/access_walk.dart';
import 'package:dsh_app/ui/onboarding/access_step.dart';
import 'package:dsh_app/ui/onboarding/onboarding_flow.dart';
import 'package:dsh_app/ui/onboarding/onboarding_scaffold.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Driver implements AccessDriver {
  AccessReadings readings = const AccessReadings(vendor: 'samsung', notifications: false, battery: false);
  final calls = <(AccessItem, bool)>[];
  @override
  Future<AccessReadings> read() async => readings;
  @override
  Future<bool> open(AccessItem item, {bool again = false}) async {
    calls.add((item, again));
    return true;
  }

  @override
  Future<bool> openAppInfo() async => false;
}

void main() {
  late _Driver driver;
  setUp(() {
    driver = _Driver();
    SharedPreferences.setMockInitialValues({});
  });
  Finder key(String name) => find.byKey(ValueKey(name));
  Future<void> render(WidgetTester tester, Widget child, {bool dark = false}) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localFootprintProvider.overrideWith((ref) async => const LocalFootprint(unpackedMb: 1100)),
          accessDriverProvider.overrideWithValue(driver),
        ],
        child: MaterialApp(theme: dark ? buildDarkTheme() : buildLightTheme(), home: child),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String name) async {
    final target = key(name);
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> skipItem(WidgetTester tester) async {
    final button = find.widgetWithText(TextButton, appL10n.accessSkipItem);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> resume(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  testWidgets('first local installation has a real start action without a remote option', (tester) async {
    const legacy = MethodChannel('dsh/legacy-import');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(legacy, (_) async => 'missing');
    addTearDown(() => messenger.setMockMethodCallHandler(legacy, null));
    var starts = 0;
    await render(tester, OnboardingFlow(step: OnboardingStep.runtime, firstRun: true, onNext: () => starts++));
    expect(find.byType(OnboardingStepBar), findsOneWidget);
    expect(starts, 0);
    await tap(tester, 'install-local-runtime');
    expect(starts, 1);
    expect(driver.calls, isEmpty);
  });
  testWidgets('skip without choosing requests nothing and leaves onboarding', (tester) async {
    var done = false;
    await render(tester, AccessStepPage(onDone: () => done = true), dark: true);
    expect(find.text(appL10n.accessReviewIntro), findsOneWidget);
    expect(tester.widget<FilledButton>(key('access-primary')).onPressed, isNotNull);
    expect(driver.calls, isEmpty);
    await tap(tester, 'access-secondary-0');
    expect(done, isTrue);
    expect(driver.calls, isEmpty);
  });
  testWidgets('system settings: denial, retry, grant, skip and reopen from summary', (tester) async {
    await render(tester, AccessStepPage(onDone: () {}));
    await tap(tester, 'access-primary');
    expect(key('access-step-storage'), findsOneWidget);
    await skipItem(tester);
    expect(key('access-step-notifications'), findsOneWidget);
    expect(driver.calls, isEmpty);
    final primary = key('access-primary').hitTestable();
    final grantCenter = tester.getCenter(primary);
    expect(grantCenter.dx, closeTo(tester.view.physicalSize.width / 2, 0.5));
    await tap(tester, 'access-primary');
    expect(driver.calls, [(AccessItem.notifications, false)]);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Returning from Settings only refreshes the current permission.
    expect(tester.getTopLeft(find.byKey(const ValueKey(AccessItem.notifications))).dx, 0);
    await tester.pumpAndSettle();
    expect(find.text(appL10n.accessNotOnYet), findsOneWidget);
    expect(tester.getCenter(primary), offsetMoreOrLessEquals(grantCenter));
    await tap(tester, 'access-primary');
    expect(driver.calls.last, (AccessItem.notifications, true));
    driver.readings = const AccessReadings(vendor: 'samsung', notifications: true, battery: false);
    await resume(tester);
    await tester.pump(AccessWalk.doneHold);
    await tester.pumpAndSettle();
    expect(key('access-step-battery'), findsNothing);
    expect(find.text(appL10n.accessNextItem), findsOneWidget);
    expect(tester.getCenter(primary), offsetMoreOrLessEquals(grantCenter));
    await tap(tester, 'access-primary');
    expect(key('access-step-battery'), findsOneWidget);
    expect(tester.getCenter(primary), offsetMoreOrLessEquals(grantCenter));
    await skipItem(tester);
    expect(key('access-step-accessibility'), findsOneWidget);
    await skipItem(tester);
    expect(key('access-step-calendar'), findsOneWidget);
    await skipItem(tester);
    expect(find.text(appL10n.accessSummaryLeft(4)), findsOneWidget);
    expect(find.text(appL10n.accessStateOn), findsOneWidget);
    expect(find.text(appL10n.accessStateOff), findsOneWidget);
    await tap(tester, 'access-item-battery');
    await tap(tester, 'access-primary');
    expect(driver.calls.last, (AccessItem.battery, false));
    driver.readings = const AccessReadings(vendor: 'samsung', notifications: true, battery: true);
    await resume(tester);
    await tester.pump(AccessWalk.doneHold);
    await tester.pumpAndSettle();
    expect(find.text(appL10n.accessNextItem), findsOneWidget);
    await tap(tester, 'access-primary');
    expect(find.text(appL10n.accessSummaryLeft(3)), findsOneWidget);
    expect(driver.calls.length, 3);
  });
  testWidgets('unreadable permission does not get a false checkmark', (tester) async {
    driver.readings = const AccessReadings(battery: true);
    await render(tester, AccessStepPage(onDone: () {}), dark: true);
    await tap(tester, 'access-primary');
    expect(key('access-step-storage'), findsOneWidget);
    expect(find.text(appL10n.accessReadFailed), findsOneWidget);
    await skipItem(tester);
    expect(key('access-step-notifications'), findsOneWidget);
    expect(driver.calls, isEmpty);
  });
  testWidgets('an existing file grant still needs separate consent for the agent', (tester) async {
    driver.readings = const AccessReadings(storage: true, notifications: true, battery: true, accessibility: true);
    await render(tester, AccessStepPage(onDone: () {}));
    await tap(tester, 'access-primary');
    expect(key('access-step-storage'), findsOneWidget);
    expect(find.text(appL10n.accessUseExisting), findsOneWidget);
    await tap(tester, 'access-primary');
    expect(find.text(appL10n.accessFilesRiskBody), findsOneWidget);
    expect(driver.calls, isEmpty);
    await tap(tester, 'risk-confirm');
    await tester.pump(AccessWalk.doneHold);
    await tester.pumpAndSettle();
    expect(key('access-step-storage'), findsOneWidget);
    expect(key('access-step-notifications'), findsNothing);
    await tap(tester, 'access-primary');
    expect(key('access-step-notifications'), findsOneWidget);
    expect(find.text(appL10n.accessUseExisting), findsOneWidget);
    final setup = ProviderScope.containerOf(tester.element(find.byType(AccessStepPage))).read(accessSetupProvider);
    expect(setup.reviewed, {AccessItem.storage});
    expect(setup.permits(AccessItem.accessibility), isFalse);
    expect(driver.calls, isEmpty);
  });

  testWidgets('all supported settings are offered once, even if every step is skipped', (tester) async {
    driver.readings = const AccessReadings(
      vendor: 'xiaomi',
      calendar: true,
      storage: true,
      notifications: true,
      battery: true,
      accessibility: true,
    );
    await render(tester, AccessStepPage(onDone: () {}));
    await tap(tester, 'access-primary');
    for (final item in AccessItem.values) {
      expect(key('access-step-${item.name}'), findsOneWidget);
      expect(find.text(appL10n.accessSkipItem), findsOneWidget);
      await skipItem(tester);
    }
    expect(key('access-summary-card'), findsOneWidget);
    expect(find.text(appL10n.accessOnNotUsed), findsNWidgets(2));
    final setup = ProviderScope.containerOf(tester.element(find.byType(AccessStepPage))).read(accessSetupProvider);
    expect(setup.reviewed, isEmpty);
    expect(setup.skipped, AccessItem.values.toSet());
    expect(driver.calls, isEmpty);
  });

  testWidgets('calendar is requested only after a separate tap during a resumed review', (tester) async {
    SharedPreferences.setMockInitialValues({
      AccessSetupController.prefsKey: jsonEncode({
        'features': AccessFeature.values.map((f) => f.name).toList(),
        'reviewAll': true,
        'skipped': AccessItem.values.where((i) => i != AccessItem.calendar).map((i) => i.name).toList(),
      }),
    });
    driver.readings = const AccessReadings(calendar: false);
    await render(tester, AccessStepPage(onDone: () {}));
    expect(key('access-step-calendar'), findsOneWidget);
    expect(find.text(appL10n.accessCalendarWhy), findsOneWidget);
    expect(driver.calls, isEmpty);

    driver.readings = const AccessReadings(calendar: true);
    await tap(tester, 'access-primary');
    await tester.pump(AccessWalk.doneHold);
    await tester.pumpAndSettle();
    expect(driver.calls, [(AccessItem.calendar, false)]);
    expect(key('access-summary-card'), findsNothing);
    await tap(tester, 'access-primary');
    expect(key('access-summary-card'), findsOneWidget);
  });

  testWidgets('permission navigation slides one live page, with Back reversing even in flight', (tester) async {
    await render(tester, AccessStepPage(onDone: () {}, onBack: () {}));
    final storage = find.byKey(const ValueKey(AccessItem.storage), skipOffstage: false);
    final notices = find.byKey(const ValueKey(AccessItem.notifications), skipOffstage: false);
    await tester.tap(key('access-primary'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(key('review-intro'), findsNothing);
    expect(tester.getTopLeft(storage).dx, greaterThan(0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(storage).dx, 0);

    await tester.tap(find.widgetWithText(TextButton, appL10n.accessSkipItem));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(storage, findsNothing);
    expect(tester.getTopLeft(notices).dx, greaterThan(0));
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(notices, findsNothing);
    expect(tester.getTopLeft(storage).dx, lessThan(0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(storage).dx, 0);
    expect(driver.calls, isEmpty);
  });

  testWidgets('reduced motion lands on the next permission immediately, ready for input', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await render(tester, AccessStepPage(onDone: () {}));
    await tap(tester, 'access-primary');
    await tester.tap(find.widgetWithText(TextButton, appL10n.accessSkipItem));
    await tester.pump();
    expect(key('access-step-storage'), findsNothing);
    expect(tester.getTopLeft(find.byKey(const ValueKey(AccessItem.notifications))).dx, 0);
    expect(key('access-primary').hitTestable(), findsOneWidget);
    expect(driver.calls, isEmpty);
  });

  testWidgets('Back revisits permission choices without another settings launch', (tester) async {
    driver.readings = const AccessReadings(
      storage: true,
      notifications: false,
      battery: false,
      accessibility: false,
      calendar: false,
    );
    var prior = 0;
    await render(tester, AccessStepPage(onDone: () {}, onBack: () => prior++));
    await tap(tester, 'access-primary');
    await skipItem(tester);
    expect(key('access-step-notifications'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(key('access-step-storage'), findsOneWidget);
    expect(key('access-step-notifications'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(key('review-intro'), findsOneWidget);
    expect(prior, 0);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(prior, 1);
    expect(driver.calls, isEmpty);
  });

  testWidgets('return from the next onboarding page can reopen permission summary first', (tester) async {
    driver.readings = const AccessReadings(
      storage: true,
      notifications: true,
      battery: true,
      accessibility: true,
      calendar: true,
    );
    await render(tester, AccessStepPage(startAtSummary: true, onDone: () {}, onBack: () {}));
    expect(key('access-summary-card'), findsOneWidget);
    expect(key('access-step-calendar'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(key('access-step-calendar'), findsOneWidget);
    expect(key('access-summary-card'), findsNothing);
    expect(driver.calls, isEmpty);
  });

  testWidgets('runtime dialog re-reads an existing selection even without a lifecycle trip', (tester) async {
    driver.readings = const AccessReadings(storage: false);
    var complete = false;
    await render(tester, AccessWalk(items: const [AccessItem.storage], onDone: () => complete = true));
    expect(find.text(appL10n.accessGrantAction), findsOneWidget);
    driver.readings = const AccessReadings(storage: true);
    await tap(tester, 'access-primary');
    await tester.pump(AccessWalk.doneHold);
    await tester.pumpAndSettle();
    expect(driver.calls, [(AccessItem.storage, false)]);
    expect(complete, isTrue);
  });
}
