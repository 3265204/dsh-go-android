import 'package:dsh_app/share_code/settings_sanitizer.dart';
import 'package:dsh_app/state/session/drawer_destination.dart';
import 'package:dsh_app/state/session/quick_panel_state.dart';
import 'package:dsh_app/state/settings/retired_usage_stats.dart';
import 'package:dsh_app/ui/settings/index/spots.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  test('upgrading discards only retired reporting preferences', () async {
    const oldReports = <String, Object>{
      'usage_stats_enabled': true,
      'usage_stats_opt_in': true,
      'usage_stats_noticed': true,
      'usage_stats_v4_noticed': true,
      'usage_stats_days': '{"2026-12-15": {}}',
      'usage_stats_v4_ledger': '{}',
      'usage_stats_iid': 'former-install-id',
      'usage_stats_iid_since': 1,
      'usage_stats_failed_at': 2,
      'usage_stats_closed_day': '2026-12-15',
    };
    SharedPreferences.setMockInitialValues({
      ...oldReports,
      'talk.days': '{}',
      'update_auto_check': false,
      'market.engagement.me.v1': '{"likes":["plugin:demo"]}',
      QuickPanelController.itemsKey: ['settings'],
    });

    await purgeRetiredUsageStats();
    await purgeRetiredUsageStats(); // Upgrades and repeated starts are safe.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {
      'talk.days',
      'update_auto_check',
      'market.engagement.me.v1',
      QuickPanelController.itemsKey,
    });
    expect(prefs.getString('talk.days'), '{}');
    expect(prefs.getString('market.engagement.me.v1'), '{"likes":["plugin:demo"]}');
  });

  test('retired paths cannot be opened or switched back on from a profile share', () {
    expect(SettingsIndex.spotForLink('usage-stats'), isNull);
    expect(isShareableNamespace('session-log-deepseek'), isFalse);
    expect(isShareableNamespace('ui-chat'), isTrue);
  });
}
