import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/plugins/native/native_state.dart';
import 'package:dsh_app/plugins/seams/seat_models.dart';
import 'package:dsh_app/plugins/seams/seat_state.dart';
import 'package:dsh_app/plugins/seams/slot_catalog.dart';
import 'package:dsh_app/ui/plugins/plugin_app_policy.dart';
import 'package:dsh_app/ui/plugins/plugin_homepage.dart';
import 'package:dsh_app/ui/plugins/plugins_screen.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_app/ui/web/dsh_web_launcher.dart';
import 'package:dsh_app/ui/web/web_target.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('a new document can retry an open without replacing a session hop', () {
    final target = pluginHomepageTarget(const PluginBundle(name: '@sample/weather'));
    final copy = target.inSession('session').withPluginNames(const []);
    expect(copy.pluginPackage, '@sample/weather');
    expect(copy.toJson()['session'], 'session');
    expect(copy.initialOpenScript, startsWith('if (!window.__dshAppOpening)'));
    expect(copy.initialOpenScript, contains(copy.openScript));
    expect(copy.openScript, isNot(contains('!window.__dshAppOpening')));
  });

  test('the production plugin policy never mounts a Go bridge or islands', () async {
    final container = ProviderContainer(
      overrides: [
        ...appPluginOverrides,
        seatInventoryProvider.overrideWith((_) => throw StateError('native seats must not read inventory')),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(nativeBridgeProvider), isNull);
    expect(await container.read(bridgeInventoryProvider.future), isNull);
    expect(
      container.read(seatPlanProvider(const SeatRequest(slot: Slots.main, placement: SeatPlacement.page))).isEmpty,
      isTrue,
    );
  });

  testWidgets('the one plugin home button opens the standard DSH package page', (tester) async {
    final targets = <DshWebTarget>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: appPluginOverrides,
        child: MaterialApp(
          theme: buildLightTheme(),
          home: DshWebOpenScope(
            onOpen: targets.add,
            child: Scaffold(
              body: PluginHomepageButton(
                bundle: PluginBundle(
                  name: '@sample/weather',
                  enabled: true,
                  meta: PluginDisplayMeta(title: LocalizedText.plain('Weather')),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text(appL10n.pluginsOpenHomepage));
    expect(targets.single.toJson(), {
      'pluginPackage': '@sample/weather',
      'pluginItem': ['@sample/weather', 'Weather'],
    });
  });

  testWidgets('the market opens DSH Discover without loading an app catalog', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(400, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final targets = <DshWebTarget>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: appPluginOverrides,
        child: MaterialApp(
          theme: buildLightTheme(),
          home: DshWebOpenScope(
            onOpen: targets.add,
            child: const PluginsScreen(initialTab: PluginsTab.market),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(appL10n.commonOpenInWeb));
    expect(targets.single.toJson(), {'panel': 'plugins', 'pluginsTab': 'discover'});
  });
}
