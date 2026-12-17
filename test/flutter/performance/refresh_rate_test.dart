import 'package:dsh_app/performance/performance_state.dart';
import 'package:dsh_app/performance/refresh_rate.dart';
import 'package:dsh_app/state/core/android_features.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Refresh rate defaults to auto without changing saved modes', () async {
    Future<void> check(String os, String? saved, RefreshRateMode expected) async {
      SharedPreferences.setMockInitialValues({PerformancePrefsController.refreshRateKey: ?saved});
      final container = ProviderContainer(overrides: [operatingSystemProvider.overrideWithValue(os)]);
      try {
        final notifier = container.read(performancePrefsProvider.notifier);
        expect(container.read(performancePrefsProvider).refreshRate, RefreshRateMode.auto);
        await notifier.ready;
        expect(container.read(performancePrefsProvider).refreshRate, expected);
      } finally {
        container.dispose();
      }
    }

    await check('android', null, RefreshRateMode.auto);
    await check('android', 'bad', RefreshRateMode.auto);
    await check('android', 'max', RefreshRateMode.max);
    await check('android', 'auto', RefreshRateMode.auto);
    await check('android', 'system', RefreshRateMode.system);
    await check('ohos', null, RefreshRateMode.auto);
  });

  testWidgets('Android starts in auto and boosts before the first scroll frame', (tester) async {
    final service = RefreshRateService.instance;
    final os = RefreshRateService.operatingSystem;
    final calls = <MethodCall>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(RefreshRateService.channel, (call) async {
      calls.add(call);
      return null;
    });
    RefreshRateService.operatingSystem = 'android';
    service.resetForTest();
    addTearDown(() {
      RefreshRateService.operatingSystem = os;
      service.resetForTest();
      messenger.setMockMethodCallHandler(RefreshRateService.channel, null);
    });

    service.start();
    expect(calls.single, isMethodCall('setRefreshRateMode', arguments: {'mode': 'auto'}));
    calls.clear();

    service.pointerForTest(const PointerDownEvent());
    expect(calls.single, isMethodCall('setFrameActive', arguments: {'active': true}));
    await tester.pump(const Duration(milliseconds: 500));
    service.pointerForTest(const PointerMoveEvent());
    await tester.pump(const Duration(milliseconds: 250));
    expect(calls, hasLength(1), reason: 'a scroll updates the idle deadline, not the native vote');
    await tester.pump(const Duration(milliseconds: 451));
    expect(calls.last, isMethodCall('setFrameActive', arguments: {'active': false}));

    calls.clear();
    await service.setMode(RefreshRateMode.max);
    expect(calls.single, isMethodCall('setRefreshRateMode', arguments: {'mode': 'max'}));

    await service.setMode(RefreshRateMode.system);
    calls.clear();
    service.pointerForTest(const PointerDownEvent());
    await tester.pump(RefreshRateService.idleAfter);
    expect(calls, isEmpty, reason: 'explicit system mode must not cast an app vote');
  });
}
