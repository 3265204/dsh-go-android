import 'package:dsh_app/state/core/android_features.dart';
import 'package:dsh_app/state/session/drawer_destination.dart';
import 'package:dsh_app/state/session/quick_panel_state.dart';
import 'package:dsh_app/usage/usage_net.dart';
import 'package:dsh_app/usage/usage_stats.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Network implements UsageHttp {
  int calls = 0;
  @override
  Future<int> post(Uri url, String json, {Duration timeout = const Duration(seconds: 10)}) async {
    calls++;
    return 204;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a removed or duplicate destination cannot reappear from saved shortcuts', () async {
    SharedPreferences.setMockInitialValues({
      QuickPanelController.itemsKey: ['remote', 'plugins', 'settings', 'plugins', 'unknown'],
    });
    final scope = ProviderContainer();
    addTearDown(scope.dispose);
    await scope.read(quickPanelProvider.notifier).setSwipe(true);
    expect(scope.read(quickPanelProvider).items, [DrawerDestination.plugins, DrawerDestination.settings]);
    expect((await SharedPreferences.getInstance()).getStringList(QuickPanelController.itemsKey), [
      'plugins',
      'settings',
    ]);
  });

  test('no Android baseline upload, tracking, or queued identifiers without fresh opt-in', () async {
    final before = UsageBuild.active;
    UsageBuild.active = true;
    addTearDown(() => UsageBuild.active = before);
    SharedPreferences.setMockInitialValues({
      'usage_stats_enabled': true,
      UsageStatsController.iidKey: 'legacy',
      UsageStatsController.daysKey: '{}',
      UsageStatsController.v4LedgerKey: '{}',
    });
    final net = _Network();
    var resumes = 0;
    final scope = ProviderContainer(
      overrides: [
        operatingSystemProvider.overrideWithValue('android'),
        usageHttpProvider.overrideWithValue(net),
        usageResumesProvider.overrideWithValue((onResume) {
          resumes++;
          return () => resumes--;
        }),
      ],
    );
    addTearDown(scope.dispose);
    final controller = scope.read(usageStatsProvider.notifier);
    expect(scope.read(usageStatsProvider).enabled, isFalse);
    await controller.markNoticed();
    await controller.foreground();
    final prefs = await SharedPreferences.getInstance();
    void assertOff() {
      expect(scope.read(usageStatsProvider).collecting, isFalse);
      expect(controller.observesDaily, isFalse);
      expect(controller.observesChatLogUsage, isFalse);
      expect(resumes, 0);
      expect(net.calls, 0);
      for (final key in [
        'usage_stats_enabled',
        UsageStatsController.iidKey,
        UsageStatsController.daysKey,
        UsageStatsController.v4LedgerKey,
      ]) {
        expect(prefs.containsKey(key), isFalse, reason: key);
      }
    }

    assertOff();
    await controller.setEnabled(true);
    await controller.foreground();
    expect(controller.observesDaily, isTrue);
    expect(resumes, 1);
    controller.count(UsageCount.turns);
    await controller.setEnabled(false);
    await controller.foreground();
    expect(prefs.getBool(UsageStatsController.enabledKey), isFalse);
    assertOff();
  });
}
