import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/state/account/app_info.dart';
import 'package:dsh_app/state/account/update_state.dart';
import 'package:dsh_app/ui/onboarding/official_channels_page.dart';
import 'package:dsh_app/ui/settings/about_page.dart';
import 'package:dsh_app/ui/settings/settings_widgets.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_app/update/version.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _NoUpdateRequests extends AppUpdateController {
  @override
  AppUpdateState build() => const AppUpdateState(current: AppVersion(1, 0, 1), installable: false);
}

Widget _app(Widget home) => ProviderScope(
  overrides: [appUpdateProvider.overrideWith(_NoUpdateRequests.new)],
  child: MaterialApp(
    localizationsDelegates: L10n.localizationsDelegates,
    supportedLocales: L10n.supportedLocales,
    theme: buildLightTheme(),
    home: home,
  ),
);

void main() {
  testWidgets('first launch offers the fork repository and no author profiles', (tester) async {
    var continued = false;
    await tester.pumpWidget(_app(OfficialChannelsPage(onContinue: () => continued = true)));
    await tester.pumpAndSettle();
    expect(find.text(AppInfo.officialRepoHost), findsOneWidget);
    expect(find.byType(SettingsTile), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('official-channels-continue')));
    expect(continued, isTrue);
  });

  testWidgets('About retains version and license without author profile rows', (tester) async {
    await tester.pumpWidget(_app(const AboutPage()));
    await tester.pumpAndSettle();
    expect(find.text('1.0.1'), findsOneWidget);
    final rows = tester.widgetList<SettingsTile>(find.byType(SettingsTile)).toList();
    expect(rows.any((tile) => tile.spot == Spots.licenses), isTrue);
    expect(rows.where((tile) => tile.key.toString().contains('about-author-')), isEmpty);
  });
}
