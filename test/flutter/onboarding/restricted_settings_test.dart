import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/links/launcher_entries.dart';
import 'package:dsh_app/state/phone/access_state.dart';
import 'package:dsh_app/state/phone/phone_state.dart';
import 'package:dsh_app/ui/access/access_walk.dart';
import 'package:dsh_app/ui/onboarding/access_step.dart';
import 'package:dsh_app/ui/phone/phone_control_screen.dart';
import 'package:dsh_app/ui/phone/phone_disclosure_sheet.dart';
import 'package:dsh_app/ui/phone/restricted_settings_guide.dart';
import 'package:dsh_app/ui/settings/system_access_page.dart';
import 'package:dsh_app/ui/shell/system_entry_host.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_app/ui/web/web_home.dart';
import 'package:flutter/rendering.dart' show debugOnProfilePaint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Phone extends PhoneController {
  _Phone({required this.disclosed, required this.a11y});
  final bool disclosed;
  final PhoneA11yStatus a11y;
  int repairCalls = 0;

  @override
  PhoneState build() => PhoneState(
    disclosureAccepted: disclosed,
    status: PhoneStatus(enabled: true, a11y: a11y, notifications: true),
    loaded: true,
  );
  @override
  Future<bool> refresh() async => true;
  @override
  Future<bool> refreshStatus() async => true;
  @override
  Future<bool> openAccessibilitySettings() async {
    repairCalls++;
    return true;
  }
}

class _Driver implements AccessDriver {
  AccessReadings readings = const AccessReadings(accessibility: false, sdk: 35, vendor: 'xiaomi');
  final destinations = <RestrictedDestination>[];

  @override
  Future<AccessReadings> read() async => readings;

  @override
  Future<bool> open(AccessItem item, {bool again = false}) async {
    expect(item, AccessItem.accessibility);
    destinations.add(RestrictedDestination.accessibility);
    return true;
  }

  @override
  Future<bool> openAppInfo() async {
    destinations.add(RestrictedDestination.appInfo);
    return true;
  }
}

void main() {
  late _Driver driver;
  late bool finished;
  late bool consent;
  late int reviews;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    driver = _Driver();
    finished = false;
    consent = true;
    reviews = 0;
  });

  Finder key(String name) => find.byKey(ValueKey(name));
  Offset primaryCenter(WidgetTester tester) => tester.getCenter(key('access-primary').hitTestable());

  Future<void> render(
    WidgetTester tester, {
    Widget? home,
    bool disclosed = true,
    PhoneA11yStatus a11y = const PhoneA11yStatus(),
  }) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accessDriverProvider.overrideWithValue(driver),
          phoneProvider.overrideWith(() => _Phone(disclosed: disclosed, a11y: a11y)),
          phoneBlockerProvider.overrideWithValue(null),
        ],
        child: MaterialApp(
          theme: buildDarkTheme(),
          home:
              home ??
              AccessWalk(
                items: const [AccessItem.accessibility],
                waitForNext: true,
                beforeReview: (_) async {
                  reviews++;
                  return consent;
                },
                onDone: () => finished = true,
              ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> resume(WidgetTester tester, AccessReadings readings) async {
    driver.readings = readings;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  void expectGuide(WidgetTester tester, {bool advanced = true}) {
    expect(find.byType(RestrictedSettingsGuide), findsOneWidget);
    expect(find.text(appL10n.phoneRestrictedOpenInfo), findsOneWidget);
    expect(find.text(appL10n.phoneRestrictedOpenAccessibility), findsOneWidget);
    expect(find.text(appL10n.phoneRestrictedTryAccessibility), findsOneWidget);
    expect(tester.widget<GuideDiagram>(find.byType(GuideDiagram)).advanced, advanced);
  }

  testWidgets('landscape puts the guide next to the steps and keeps actions reachable at large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.8;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await render(tester);
    expectGuide(tester);
    final steps = find.text(appL10n.phoneRestrictedSteps);
    final diagram = find.text(appL10n.phoneRestrictedDiagram);
    expect(tester.getTopLeft(diagram).dy, greaterThan(tester.getTopLeft(steps).dy));

    tester.view.physicalSize = const Size(854, 390);
    tester.view.padding = const FakeViewPadding(left: 44, right: 24);
    tester.view.viewPadding = tester.view.padding;
    await tester.pumpAndSettle();
    expectGuide(tester);
    expect(tester.getTopLeft(diagram).dx, greaterThan(tester.getTopLeft(steps).dx));
    expect(tester.getTopLeft(diagram).dy, closeTo(tester.getTopLeft(steps).dy, 1));

    await tap(tester, find.text(appL10n.phoneRestrictedOpenInfo));
    expect(driver.destinations, [RestrictedDestination.appInfo]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('scrolling moves the guide without repainting its content; switching ROM updates it', (tester) async {
    driver.readings = const AccessReadings(accessibility: false, sdk: 36, manufacturer: 'samsung');
    await render(tester);
    expectGuide(tester, advanced: false);
    final beforeScroll = primaryCenter(tester);
    final position = Scrollable.of(tester.element(find.byType(RestrictedSettingsGuide))).position;
    final content = {
      tester.renderObject(find.text(RomFamily.xiaomi.label)),
      tester.renderObject(find.text(appL10n.phoneRestrictedTryAccessibility)),
      tester.renderObject(find.byType(GuideDiagram)),
    };
    final previous = debugOnProfilePaint;
    var paints = 0;
    try {
      debugOnProfilePaint = (node) {
        if (content.contains(node)) paints++;
      };
      for (var i = 1; i <= 24; i++) {
        position.jumpTo(position.maxScrollExtent * i / 24);
        await tester.pump(const Duration(milliseconds: 8));
      }
      expect(position.pixels, greaterThan(0));
      expect(paints, 0);
      expect(primaryCenter(tester), offsetMoreOrLessEquals(beforeScroll));
      await tap(tester, find.text(RomFamily.xiaomi.label));
      expectGuide(tester);
      expect(paints, greaterThan(0));
    } finally {
      debugOnProfilePaint = previous;
    }
  });

  testWidgets('walk shows the illustrated guide without opening a second page and respects consent', (tester) async {
    consent = false;
    await render(tester);
    expectGuide(tester);
    expect(reviews, 0);
    await tap(tester, find.text(appL10n.phoneRestrictedOpenInfo));
    expect(reviews, 1);
    expect(driver.destinations, isEmpty);
    expectGuide(tester);
    consent = true;
    await tap(tester, key('access-restricted-alternate'));
    expect(reviews, 2);
    expect(driver.destinations, [RestrictedDestination.appInfo]);
    await resume(tester, driver.readings);
    expect(finished, isFalse);
    await tap(tester, key('access-primary'));
    expect(driver.destinations.last, RestrictedDestination.accessibility);
  });

  testWidgets('App info does not grant accessibility: re-read each time and wait for Next', (tester) async {
    AccessReadings reading(RestrictedSettingsState state, {bool enabled = false}) =>
        AccessReadings(accessibility: enabled, restricted: state, manufacturer: 'samsung');
    driver.readings = reading(RestrictedSettingsState.guarded);
    await render(tester);
    expectGuide(tester, advanced: false);
    final recommendedCenter = primaryCenter(tester);
    await tap(tester, key('access-primary'));
    await resume(tester, reading(RestrictedSettingsState.acknowledged));
    expectGuide(tester, advanced: false);
    expect(primaryCenter(tester), offsetMoreOrLessEquals(recommendedCenter));
    await tap(tester, key('access-primary'));
    await resume(tester, reading(RestrictedSettingsState.clear));
    expectGuide(tester, advanced: false);
    expect(primaryCenter(tester), offsetMoreOrLessEquals(recommendedCenter));
    expect(find.text(appL10n.accessNextItem), findsNothing);
    await tap(tester, key('access-primary'));
    await resume(tester, reading(RestrictedSettingsState.clear, enabled: true));
    expect(driver.destinations, [
      RestrictedDestination.accessibility,
      RestrictedDestination.appInfo,
      RestrictedDestination.accessibility,
    ]);
    expect(reviews, 1);
    expect(key('access-restricted'), findsNothing);
    expect(finished, isFalse);
    expect(primaryCenter(tester), offsetMoreOrLessEquals(recommendedCenter));
    await tap(tester, find.text(appL10n.accessNextItem));
    expect(finished, isTrue);
  });

  testWidgets('unreported restrictions: suggest App info after an unsuccessful Accessibility visit', (tester) async {
    await render(tester);
    await tap(tester, key('access-primary'));
    await resume(tester, driver.readings);
    expectGuide(tester);
    await tap(tester, key('access-primary'));
    expect(driver.destinations, [RestrictedDestination.accessibility, RestrictedDestination.appInfo]);
    expect(finished, isFalse);
  });

  testWidgets('a ROM reporting clear still shows the guide at large text sizes', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    driver.readings = const AccessReadings(accessibility: false, sdk: 35, restricted: RestrictedSettingsState.clear);
    await render(tester);
    tester.view.physicalSize = const Size(320, 640);
    await tester.pumpAndSettle();
    expectGuide(tester, advanced: false);
    await tap(tester, key('access-primary'));
    await resume(tester, driver.readings);
    expectGuide(tester, advanced: false);
    await tap(tester, find.text(appL10n.phoneRestrictedOpenInfo));
    expect(driver.destinations, [RestrictedDestination.accessibility, RestrictedDestination.appInfo]);
    expect(finished, isFalse);
  });

  testWidgets('Android 12 has no restricted-settings switch to explain', (tester) async {
    driver.readings = const AccessReadings(accessibility: false, sdk: 32);
    await render(tester);
    expect(find.byType(RestrictedSettingsGuide), findsNothing);
    await tap(tester, key('access-primary'));
    expect(driver.destinations, [RestrictedDestination.accessibility]);
  });

  testWidgets('onboarding summary retries use the guide and let users decline without enabling', (tester) async {
    await render(tester, home: AccessStepPage(startAtSummary: true, onDone: () {}), disclosed: false);
    await tap(tester, key('access-item-accessibility'));
    expectGuide(tester);
    await tap(tester, find.text(appL10n.phoneRestrictedOpenInfo));
    expect(find.byType(PhoneDisclosureSheet), findsOneWidget);
    await tap(tester, find.text(appL10n.commonBack));
    expectGuide(tester);
    expect(driver.destinations, isEmpty);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(key('access-summary-card'), findsOneWidget);
  });

  testWidgets('system permissions: guide is shared, declining disclosure never opens Android', (tester) async {
    await render(tester, home: const SystemAccessPage(), disclosed: false);
    await tap(tester, key('access-item-accessibility'));
    expectGuide(tester);
    expect(driver.destinations, isEmpty);
    await tap(tester, find.text(appL10n.phoneRestrictedOpenAccessibility));
    expect(find.byType(PhoneDisclosureSheet), findsOneWidget);
    await tap(tester, find.text(appL10n.phoneDisclosureNotNow));
    expectGuide(tester);
    expect(driver.destinations, isEmpty);
  });

  testWidgets('phone control: the main enable action enters the same guide, not Settings', (tester) async {
    await render(tester, home: const PhoneControlScreen());
    await tap(tester, find.descendant(of: key('phone-accessibility'), matching: find.byType(FilledButton)));
    expectGuide(tester);
    expect(driver.destinations, isEmpty);
    await tap(tester, find.text(appL10n.phoneRestrictedOpenAccessibility));
    expect(driver.destinations, [RestrictedDestination.accessibility]);
    await resume(tester, const AccessReadings(accessibility: true));
    await tester.pump(AccessWalk.doneHold);
    await tester.pumpAndSettle();
    expect(find.byType(RestrictedSettingsGuide), findsNothing);
    expect(find.byType(PhoneControlScreen), findsOneWidget);
  });

  testWidgets('phone control: an enabled but disconnected service uses repair, not consent', (tester) async {
    await render(tester, home: const PhoneControlScreen(), a11y: const PhoneA11yStatus(enabled: true));
    final container = ProviderScope.containerOf(tester.element(find.byType(PhoneControlScreen)));
    await tap(tester, find.descendant(of: key('phone-accessibility'), matching: find.byType(FilledButton)));
    expect((container.read(phoneProvider.notifier) as _Phone).repairCalls, 1);
    expect(find.byType(RestrictedSettingsGuide), findsNothing);
    expect(driver.destinations, isEmpty);
  });

  for (final host in [const SystemEntryHost(), const WebEntryHost()]) {
    testWidgets('${host.runtimeType}: internal repair notification opens the guide, not a grant', (tester) async {
      await render(tester, home: Scaffold(body: host));
      final container = ProviderScope.containerOf(tester.element(find.byWidget(host)));
      final entry = LauncherEntry.parse({'kind': 'accessibility'})!;
      container.read(launcherBridgeProvider).add(entry);
      await tester.pumpAndSettle();
      expectGuide(tester);
      expect(driver.destinations, isEmpty);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      driver.readings = const AccessReadings(accessibility: true);
      container.read(launcherBridgeProvider).add(entry);
      await tester.pumpAndSettle();
      expect(find.byType(RestrictedSettingsGuide), findsNothing);
      expect(driver.destinations, isEmpty);
    });
  }

  testWidgets('an enabled service does not show restricted settings during review', (tester) async {
    driver.readings = const AccessReadings(accessibility: true, restricted: RestrictedSettingsState.guarded);
    await render(tester);
    expect(key('access-restricted'), findsNothing);
    expect(find.text(appL10n.accessUseExisting), findsOneWidget);
    expect(driver.destinations, isEmpty);
  });
}
