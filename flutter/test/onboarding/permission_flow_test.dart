import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/runtime/local_footprint.dart';
import 'package:dsh_app/state/core/android_features.dart';
import 'package:dsh_app/state/phone/access_state.dart';
import 'package:dsh_app/ui/access/access_walk.dart';
import 'package:dsh_app/ui/onboarding/access_step.dart';
import 'package:dsh_app/ui/onboarding/onboarding_flow.dart';
import 'package:dsh_app/ui/onboarding/onboarding_scaffold.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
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
          operatingSystemProvider.overrideWithValue('android'),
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

  Future<void> resume(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  testWidgets('first local installation has a real start action without a remote option', (tester) async {
    var starts = 0;
    await render(
      tester,
      OnboardingFlow(
        step: OnboardingStep.runtime,
        onWelcomeDone: () {},
        onOfficialChannelsDone: () {},
        onRuntimeDone: () {},
        onKeyDone: () {},
        onLocal: () => starts++,
      ),
    );
    expect(find.byType(OnboardingStepBar), findsOneWidget);
    expect(starts, 0);
    await tap(tester, 'install-local-runtime');
    expect(starts, 1);
    expect(driver.calls, isEmpty);
  });
  testWidgets('skip without choosing requests nothing and leaves onboarding', (tester) async {
    var done = false;
    await render(tester, AccessStepPage(onDone: () => done = true), dark: true);
    expect(find.text(appL10n.accessFeaturePhoneNeeds), findsOneWidget);
    expect(tester.widget<FilledButton>(key('access-primary')).onPressed, isNull);
    expect(key('access-feature-files'), findsOneWidget);
    expect(key('access-feature-phone'), findsOneWidget);
    await tap(tester, 'access-secondary-0');
    expect(done, isTrue);
    expect(driver.calls, isEmpty);
  });
  testWidgets('system settings: denial, retry, grant, skip and reopen from summary', (tester) async {
    await render(tester, AccessStepPage(onDone: () {}));
    await tap(tester, 'access-feature-background');
    await tap(tester, 'access-primary');
    expect(key('access-step-notifications'), findsOneWidget);
    expect(driver.calls, isEmpty);
    await tap(tester, 'access-primary');
    expect(driver.calls, [(AccessItem.notifications, false)]);
    await resume(tester);
    expect(find.text(appL10n.accessNotOnYet), findsOneWidget);
    await tap(tester, 'access-primary');
    expect(driver.calls.last, (AccessItem.notifications, true));
    driver.readings = const AccessReadings(vendor: 'samsung', notifications: true, battery: false);
    await resume(tester);
    await tester.pump(AccessWalk.doneHold);
    await tester.pumpAndSettle();
    expect(key('access-step-battery'), findsOneWidget);
    await tap(tester, 'access-secondary-0');
    expect(find.text(appL10n.accessSummaryLeft(1)), findsOneWidget);
    expect(find.text(appL10n.accessStateOn), findsOneWidget);
    expect(find.text(appL10n.accessStateOff), findsOneWidget);
    await tap(tester, 'access-item-battery');
    await tap(tester, 'access-primary');
    expect(driver.calls.last, (AccessItem.battery, false));
    driver.readings = const AccessReadings(vendor: 'samsung', notifications: true, battery: true);
    await resume(tester);
    await tester.pump(AccessWalk.doneHold);
    await tester.pumpAndSettle();
    expect(find.text(appL10n.accessSummaryAllSet), findsOneWidget);
    expect(driver.calls.length, 3);
  });
  testWidgets('unreadable permission does not get a false checkmark', (tester) async {
    driver.readings = const AccessReadings(battery: true);
    await render(tester, AccessStepPage(onDone: () {}), dark: true);
    await tap(tester, 'access-feature-background');
    await tap(tester, 'access-primary');
    expect(find.text(appL10n.accessReadFailed), findsOneWidget);
    await tap(tester, 'access-secondary-1');
    expect(find.text(appL10n.accessSummaryLeft(1)), findsOneWidget);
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
