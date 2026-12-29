import 'dart:async';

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
}
