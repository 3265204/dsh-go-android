import 'dart:async';

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/state/phone/access_state.dart';
import 'package:dsh_app/ui/access/access_walk.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Driver extends Fake implements AccessDriver {
  final requests = <Completer<AccessReadings>>[];

  @override
  Future<AccessReadings> read() {
    final request = Completer<AccessReadings>();
    requests.add(request);
    return request.future;
  }
}

void main() {
  late _Driver driver;
  late ProviderContainer container;

  setUp(() {
    driver = _Driver();
    container = ProviderContainer.test(overrides: [accessDriverProvider.overrideWithValue(driver)]);
  });

  test('a slow initial reading cannot undo a grant observed on return from Settings', () async {
    final initial = container.read(accessReadingsProvider.future);
    final resumed = container.read(accessReadingsProvider.notifier).refresh();
    driver.requests.last.complete(const AccessReadings(accessibility: true));
    expect((await resumed).accessibility, isTrue);
    driver.requests.first.complete(const AccessReadings(accessibility: false));
    await initial;
    await container.pump();
    expect(container.read(accessReadingsProvider).requireValue.accessibility, isTrue);
  });

  test('overlapping refreshes share the newest result, including a revoked permission', () async {
    final controller = container.read(accessReadingsProvider.notifier);
    driver.requests.single.complete(const AccessReadings(calendar: true));
    await container.read(accessReadingsProvider.future);
    final first = controller.refresh();
    final last = controller.refresh();
    expect(container.read(accessReadingsProvider).value?.calendar, isTrue);
    driver.requests.last.complete(const AccessReadings(calendar: false));
    expect((await last).calendar, isFalse);
    driver.requests[1].complete(const AccessReadings(calendar: true));
    expect((await first).calendar, isFalse);
    expect(container.read(accessReadingsProvider).requireValue.calendar, isFalse);
  });

  test('a failed new reading stays unknown even if an older one succeeds', () async {
    final controller = container.read(accessReadingsProvider.notifier);
    final refresh = controller.refresh();
    driver.requests.last.completeError(StateError('unavailable'));
    expect((await refresh).storage, isNull);
    driver.requests.first.complete(const AccessReadings(storage: true));
    await container.pump();
    expect(container.read(accessReadingsProvider).requireValue.storage, isNull);
  });

  test('an older grant is not published while the latest read is pending', () async {
    final controller = container.read(accessReadingsProvider.notifier);
    driver.requests.single.complete(const AccessReadings(calendar: false));
    await container.read(accessReadingsProvider.future);
    final first = controller.refresh();
    final last = controller.refresh();
    driver.requests[1].complete(const AccessReadings(calendar: true));
    await container.pump();
    expect(container.read(accessReadingsProvider).value?.calendar, isFalse);
    driver.requests.last.complete(const AccessReadings(calendar: false));
    expect((await first).calendar, isFalse);
    expect((await last).calendar, isFalse);
  });

  testWidgets('a late grant after revocation cannot advance the permission guide', (tester) async {
    SharedPreferences.setMockInitialValues({});
    var completed = 0;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildLightTheme(),
          home: AccessWalk(items: const [AccessItem.calendar], onDone: () => completed++),
        ),
      ),
    );
    driver.requests.single.complete(const AccessReadings(calendar: false));
    await tester.pumpAndSettle();
    Future<void> resume() async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
    }

    await resume();
    await resume();
    driver.requests.last.complete(const AccessReadings(calendar: false));
    await tester.pumpAndSettle();
    driver.requests[1].complete(const AccessReadings(calendar: true));
    await tester.pumpAndSettle();
    await tester.pump(AccessWalk.doneHold);
    expect(completed, 0);
    await resume();
    driver.requests.last.complete(const AccessReadings(calendar: true));
    await tester.pumpAndSettle();
    await tester.pump(AccessWalk.doneHold);
    expect(completed, 1);
  });

  Future<void> showGuide(WidgetTester tester, AccessWalk guide) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: buildLightTheme(), home: guide),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a tap while refreshing cannot confirm a revoked calendar grant', (tester) async {
    var reviewed = 0;
    await showGuide(
      tester,
      AccessWalk(
        items: const [AccessItem.calendar],
        beforeReview: (_) async => true,
        onReviewed: (_) => reviewed++,
        waitForNext: true,
        onDone: () {},
      ),
    );
    driver.requests.single.complete(const AccessReadings(calendar: true));
    await tester.pumpAndSettle();
    expect(find.text(appL10n.accessUseExisting), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(container.read(accessReadingsProvider).isLoading, isTrue);
    final button = find.byKey(const ValueKey('access-primary'));
    if (button.evaluate().isNotEmpty) await tester.tap(button, warnIfMissed: false);
    await tester.pump();
    driver.requests.last.complete(const AccessReadings(calendar: false));
    await tester.pumpAndSettle();
    expect(container.read(accessReadingsProvider).requireValue.calendar, isFalse);
    expect(reviewed, 0);
    expect(find.text(appL10n.accessIsOn), findsNothing);
    expect(find.text(appL10n.accessNextItem), findsNothing);
  });

  testWidgets('opening a guide during refresh waits before skipping an existing grant', (tester) async {
    var completed = 0;
    final initial = container.read(accessReadingsProvider.future);
    driver.requests.single.complete(const AccessReadings(calendar: true));
    await initial;
    final pending = container.read(accessReadingsProvider.notifier).refresh();
    expect(container.read(accessReadingsProvider).isLoading, isTrue);
    await showGuide(tester, AccessWalk(items: const [AccessItem.calendar], revisit: true, onDone: () => completed++));
    driver.requests.last.complete(const AccessReadings(calendar: false));
    await pending;
    await tester.pumpAndSettle();
    expect(completed, 0);
    expect(find.byKey(const ValueKey('access-step-calendar')), findsOneWidget);
  });

  testWidgets('revocation during the checkmark delay cancels automatic completion', (tester) async {
    var completed = 0;
    await showGuide(tester, AccessWalk(items: const [AccessItem.calendar], onDone: () => completed++));
    driver.requests.single.complete(const AccessReadings(calendar: false));
    await tester.pumpAndSettle();

    final controller = container.read(accessReadingsProvider.notifier);
    final granted = controller.refresh();
    driver.requests.last.complete(const AccessReadings(calendar: true));
    await granted;
    await tester.pump();
    expect(find.text(appL10n.accessIsOn), findsOneWidget);

    final revoked = controller.refresh();
    await tester.pump(AccessWalk.doneHold);
    expect(completed, 0);
    driver.requests.last.complete(const AccessReadings(calendar: false));
    await revoked;
    await tester.pumpAndSettle();
    expect(completed, 0);
    expect(find.text(appL10n.accessIsOn), findsNothing);

    final restored = controller.refresh();
    driver.requests.last.complete(const AccessReadings(calendar: true));
    await restored;
    await tester.pump(AccessWalk.doneHold);
    expect(completed, 1);
  });

  testWidgets('skip during refresh chooses the next step from the new reading', (tester) async {
    var completed = 0;
    await showGuide(
      tester,
      AccessWalk(items: const [AccessItem.storage, AccessItem.calendar], onDone: () => completed++),
    );
    driver.requests.single.complete(const AccessReadings(storage: false, calendar: true));
    await tester.pumpAndSettle();
    final pending = container.read(accessReadingsProvider.notifier).refresh();
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('access-secondary-0')));
    await tester.pump();
    expect(completed, 0);
    driver.requests.last.complete(const AccessReadings(storage: true, calendar: false));
    await pending;
    await tester.pumpAndSettle();
    expect(completed, 0);
    expect(find.byKey(const ValueKey('access-step-calendar')), findsOneWidget);
  });

  testWidgets('a failed reread revokes a previous check without undoing consent', (tester) async {
    var reviewed = 0;
    await showGuide(
      tester,
      AccessWalk(
        items: const [AccessItem.calendar],
        beforeReview: (_) async => true,
        onReviewed: (_) => reviewed++,
        waitForNext: true,
        onDone: () {},
      ),
    );
    driver.requests.single.complete(const AccessReadings(calendar: true));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('access-primary')));
    await tester.pumpAndSettle();
    expect(reviewed, 1);
    final pending = container.read(accessReadingsProvider.notifier).refresh();
    driver.requests.last.completeError(StateError('read failed'));
    await pending;
    await tester.pumpAndSettle();
    expect(find.text(appL10n.accessReadFailed), findsOneWidget);
    expect(find.text(appL10n.accessNextItem), findsNothing);
    expect(reviewed, 1);
  });
}
