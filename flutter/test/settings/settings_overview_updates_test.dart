import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/account/account_state.dart';
import 'package:dsh_app/state/account/balance_state.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:dsh_app/ui/settings/settings_overview.dart';
import 'package:dsh_app/ui/settings/settings_tile.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Runtime extends LocalRuntimeController {
  @override
  LocalRuntimeState build() => const LocalRuntimeState(status: RuntimeStatus(phase: RuntimePhase.running));

  void publish(RuntimeStatus status, {RuntimeNotice? notice}) {
    state = LocalRuntimeState(status: status, notice: notice);
  }
}

void main() {
  testWidgets('only a visible engine change rebuilds the settings overview', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final runtime = _Runtime();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountProvider.overrideWithBuild((ref, notifier) => const AccountState(phase: AccountPhase.signedOut)),
          settingsProvider.overrideWithBuild((ref, notifier) => const AppSettings()),
          balanceProvider.overrideWithBuild((ref, notifier) => const BalanceState()),
          accountWalletBalanceProvider.overrideWithValue(null),
          localRuntimeProvider.overrideWith(() => runtime),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const Scaffold(body: SettingsOverview()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final tile = find.byType(SettingsTile).last;
    final initial = tester.widget<SettingsTile>(tile);
    expect(initial.subtitle, appL10n.commonRunning);

    for (var i = 0; i < 10; i++) {
      runtime.publish(
        RuntimeStatus(phase: RuntimePhase.running, networkBlocked: i.isEven),
        notice: RuntimeNotice(i, 'unrelated notice'),
      );
      await tester.pump();
      expect(tester.widget(tile), same(initial));
    }

    runtime.publish(const RuntimeStatus(phase: RuntimePhase.installed));
    await tester.pump();
    expect(tester.widget<SettingsTile>(tile).subtitle, appL10n.commonStopped);
  });
}
