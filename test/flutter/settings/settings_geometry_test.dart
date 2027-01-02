import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/account/account_state.dart';
import 'package:dsh_app/state/account/app_info.dart';
import 'package:dsh_app/state/account/balance_state.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:dsh_app/ui/common/overview_card.dart';
import 'package:dsh_app/ui/settings/search/settings_search_page.dart';
import 'package:dsh_app/ui/settings/search/recent_searches.dart';
import 'package:dsh_app/ui/settings/settings_overview.dart';
import 'package:dsh_app/ui/settings/settings_widgets.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Account and engine are separate aligned settings rows', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountProvider.overrideWithBuild((ref, notifier) => const AccountState(phase: AccountPhase.signedOut)),
          settingsProvider.overrideWithBuild((ref, notifier) => const AppSettings()),
          balanceProvider.overrideWithBuild((ref, notifier) => const BalanceState()),
          accountWalletBalanceProvider.overrideWithValue(null),
          localRuntimeProvider.overrideWithBuild((ref, notifier) => const LocalRuntimeState()),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const Scaffold(body: SettingsOverview()),
        ),
      ),
    );
    final account = find.text(appL10n.hubSettingsSignInAccount);
    final engine = find.text(appL10n.hubSettingsEngine);
    expect(tester.getTopLeft(account).dx, tester.getTopLeft(engine).dx);
    expect(find.byType(OverviewChevron), findsNWidgets(2));
    expect(find.byType(Divider), findsOneWidget);
    final transfer = find.byKey(const ValueKey('export-dsh-data'));
    expect(transfer, AppInfo.legacy ? findsOneWidget : findsNothing);
    if (AppInfo.legacy) expect(tester.getBottomLeft(transfer).dy, lessThan(tester.getTopLeft(account).dy));
    expect(find.byKey(SpotKey(SettingsIndex.entry(SettingsPageId.account).id)), findsOneWidget);
  });

  testWidgets('A recent search reopens matching settings in a flat list', (tester) async {
    SharedPreferences.setMockInitialValues({
      RecentSearches.key: ['API'],
    });
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: buildDarkTheme(), home: const SettingsSearchPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(appL10n.searchRecent), findsOneWidget);
    await tester.tap(find.text('API'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, 'API');
    expect(find.text(appL10n.searchRecent), findsNothing);
    expect(find.byType(SettingsTile), findsWidgets);
  });

  testWidgets('Settings rows and separators share a 24dp gutter', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        home: Scaffold(
          body: SettingsSection(
            title: 'Group',
            children: [
              SettingsTile(title: 'Open', onTap: () {}),
              SettingsSwitchTile(title: 'Toggle', subtitle: 'Detail', value: false, onChanged: (_) {}),
            ],
          ),
        ),
      ),
    );
    final bounds = tester.getRect(find.byType(SettingsSection));
    for (final text in ['Group', 'Open', 'Toggle', 'Detail']) {
      expect(tester.getTopLeft(find.text(text)).dx - bounds.left, 24);
    }
    final rows = find.byType(SettingsTile);
    expect(tester.getSize(rows.first).height, 56);
    expect(tester.getSize(rows.last).height, 68);
    final divider = tester.widget<Divider>(find.byType(Divider));
    expect(divider.indent, 24);
    expect(divider.endIndent, 24);
    for (final control in [find.byType(OverviewChevron), find.byType(Switch)]) {
      // Both controls have 4dp of visual padding inside the hit box.
      expect(bounds.right - tester.getTopRight(control).dx, 20);
    }
  });

  testWidgets('Long diagnostic labels leave room for the value on narrow screens', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildDarkTheme(),
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
            child: const SizedBox(
              width: 320,
              child: InfoRow(label: 'Installed application version', value: 'r1.0'),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.text('r1.0')).width, greaterThan(0));
    expect(tester.getBottomRight(find.text('r1.0')).dx, lessThanOrEqualTo(296));
  });
}
