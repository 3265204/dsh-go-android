import 'dart:convert';

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/state/engine/hosts_state.dart';
import 'package:dsh_app/state/plugins/plugin_web_index.dart';
import 'package:dsh_app/state/plugins/plugins_state.dart';
import 'package:dsh_app/state/session/read_list_cache.dart';
import 'package:dsh_app/state/session/read_list_identity.dart';
import 'package:dsh_app/ui/plugins/plugin_app_policy.dart';
import 'package:dsh_app/ui/plugins/plugin_detail_pane.dart';
import 'package:dsh_app/ui/plugins/plugin_web_pane.dart';
import 'package:dsh_app/ui/plugins/plugin_widgets.dart';
import 'package:dsh_app/ui/plugins/plugins_screen.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const bundles = [
  PluginBundle(
    name: '@demo/box',
    version: '1.0.0',
    installed: true,
    description: 'Boxes for a rainy day',
    rows: [PluginBundleRow(rowId: 'first', moduleName: 'Box component')],
  ),
  PluginBundle(name: '@demo/cloud', version: '2.0.1', installed: true),
  PluginBundle(name: '@demo/optional', optional: true, official: true),
  PluginBundle(name: '@demo/infrastructure'),
];

class _Installed extends InstalledPluginsController {
  _Installed(this.packages);

  final List<PluginBundle> packages;

  @override
  Future<List<PluginBundle>?> build() async => packages;

  @override
  Future<void> refresh() async {}
}

class _RemovalHost extends DshHttpCarrier {
  _RemovalHost() : super(DshConnection(Uri.parse('http://127.0.0.1')));
  int removed = 0;

  @override
  Future<RpcResult> call(String endpoint, Map<String, Object?> args, {Duration? timeout}) async {
    if (endpoint == 'pluginManager/listBundles') {
      return RpcOk([
        if (removed == 0) {'name': 'sample', 'version': '1.0.0', 'removable': true, 'installed': true, 'enabled': true},
      ]);
    }
    if (endpoint == 'pluginManager/removeBundle' && args['name'] == 'sample') {
      removed++;
      return const RpcOk({'application': 'applied', 'changed': true});
    }
    throw StateError('Unexpected call $endpoint');
  }
}

Future<void> open(
  WidgetTester tester,
  Size size, {
  bool readOnly = false,
  double scale = 1,
  List<PluginBundle> packages = bundles,
}) async {
  SharedPreferences.setMockInitialValues({});
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final client = DshClient(DshConnection(Uri.parse('http://127.0.0.1')));
  addTearDown(client.close);
  final host = PluginHost(client: client, kind: HostKind.local, label: 'Local');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...appPluginOverrides,
        pluginHostProvider.overrideWithValue(host),
        installedPluginsProvider.overrideWith(() => _Installed(packages)),
        pluginListViewProvider.overrideWithValue(
          ReadListView<CachedPlugins>(
            authoritative: true,
            readOnly: readOnly,
            status: readOnly ? ReadListStatus.failed : ReadListStatus.current,
          ),
        ),
      ],
      child: MaterialApp(
        theme: buildLightTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: const PluginsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('an embedded form can only size its own bounded viewport', () {
    expect(pluginPanelSize('{"name":"sample","height":165}', 'sample')?.height, 165);
    expect(pluginPanelSize('{"name":"sample","height":1}', 'sample')?.height, 96);
    expect(pluginPanelSize('{"name":"sample","height":90000}', 'sample')?.height, 4096);
    for (final message in [
      '{',
      '[]',
      '{"height":1}',
      '{"name":"other","height":90}',
      '{"name":"sample","height":-1}',
      '{"name":"sample","height":165,"modal":"true"}',
      '{"name":"other","height":165,"modal":true}',
    ]) {
      expect(pluginPanelSize(message, 'sample'), isNull);
    }
  });

  test('a short form scrolls its web dialog, then releases the gesture to Flutter', () {
    const owner = 'sample';
    final short = pluginPanelSize('{"name":"sample","height":165}', owner);
    final opened = pluginPanelSize('{"name":"sample","height":165,"modal":true}', owner);
    final closed = pluginPanelSize('{"name":"sample","height":165,"modal":false}', owner);
    expect(pluginPanelLayout(short, owner, 400), (height: 167.0, scrollable: false));
    expect(pluginPanelLayout(opened, owner, 400), (height: 400.0, scrollable: true));
    expect(pluginPanelLayout(opened, owner, 180), (height: 180.0, scrollable: true));
    expect(pluginPanelLayout(opened, 'different', 400), (height: 184.0, scrollable: true));
    expect(pluginPanelLayout(closed, owner, 400), (height: 167.0, scrollable: false));
    final tall = pluginPanelSize('{"name":"sample","height":820,"modal":false}', owner);
    expect(pluginPanelLayout(tall, owner, 400), (height: 400.0, scrollable: true));
  });

  test('local archives do not overwrite existing or reserved official packages', () {
    expect(conflictsWithLocalInstall(bundles, '@demo/box'), isTrue);
    expect(conflictsWithLocalInstall(bundles, '@demo/optional'), isTrue);
    expect(conflictsWithLocalInstall(bundles, '@demo/other'), isFalse);
    expect(pluginSourceLabel(appL10n, 'file:/app/private/example.tgz'), appL10n.pluginsLocalSource);
    expect(pluginSourceLabel(appL10n, 'https://example.org/path?x=1'), 'example.org');
    expect(pluginSourceLabel(appL10n, '^1.2.3'), '^1.2.3');
  });

  testWidgets('the Web login waits for the undo window or the real removal', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final carrier = _RemovalHost();
    final client = DshClient.withCarrier(carrier);
    addTearDown(client.close);
    final host = PluginHost(client: client, kind: HostKind.local, label: 'Local');
    final container = ProviderContainer.test(
      overrides: [
        pluginHostProvider.overrideWithValue(host),
        readListIdentityProvider.overrideWithValue(const ReadListIdentity('sample')),
      ],
    );
    final events = <bool>[];
    container.listen(pluginRemovalPendingProvider, (_, value) => events.add(value), fireImmediately: true);
    await tester.pump();
    final controller = container.read(installedPluginsProvider.notifier);
    final bundle = container.read(installedPluginsProvider).requireValue!.single;
    final first = controller.scheduleRemoval(bundle);
    await tester.pump();
    expect(container.read(pluginRemovalPendingProvider), isTrue);
    expect(container.read(installedPluginsProvider).requireValue, isEmpty);
    expect(first.undo(), isTrue);
    await tester.pump();
    expect(carrier.removed, 0);
    expect(container.read(pluginRemovalPendingProvider), isFalse);
    final again = controller.scheduleRemoval(bundle);
    await tester.pump();
    expect(container.read(pluginRemovalPendingProvider), isTrue);
    await tester.pump(InstalledPluginsController.removalUndoWindow);
    expect((await again.done)?.succeeded, isTrue);
    expect(carrier.removed, 1);
    expect(container.read(installedPluginsProvider).requireValue, isEmpty);
    expect(container.read(pluginRemovalPendingProvider), isFalse);
    expect(events, [false, true, false, true, false]);
    await tester.pump();
  });

  test('reordered refresh keeps the WebView and a version or row change invalidates it', () {
    expect(pluginWebGraph(bundles), pluginWebGraph(bundles.reversed.toList()));
    expect(pluginWebGraph(bundles), isNot(pluginWebGraph(bundles.skip(1).toList())));
    expect(
      pluginWebGraph([bundles.first]),
      isNot(pluginWebGraph([const PluginBundle(name: '@demo/box', version: '1.0.0', installed: true)])),
    );
    expect(
      pluginWebGraph([bundles[1]]),
      isNot(pluginWebGraph([const PluginBundle(name: '@demo/cloud', version: '2.0.2', installed: true)])),
    );
  });

  test('WebView reports only active config slots and unique registered tabs', () {
    final data = jsonEncode({
      'configs': ['@demo/box', 'disabled', '@demo/box', 4, null],
      'items': [
        {'id': 'shell', 'label': 'Terminal'},
        {'id': 'shell:broken', 'label': 'Bad\nName'},
        {'id': 'same', 'label': 'A'},
        {'id': 'same', 'label': 'B'},
      ],
      'rows': ['@demo/box#clock', '@demo/cloud#clock', 'clock', '@demo/box#', null, 5],
      'tabs': [
        {'id': 'counter', 'label': 'Count'},
        {'id': 'installed', 'label': 'Ignore'},
        {'id': 'duplicate', 'label': 'One'},
        {'id': 'duplicate', 'label': 'Two'},
        {'id': 'blank', 'label': ''},
        {'id': 'hidden', 'label': '\u202ereversed'},
        {'id': 'too-long', 'label': 'x' * 257},
        null,
      ],
    });
    for (final input in [data, jsonEncode(data)]) {
      final index = PluginWebIndex.parse(input, {'@demo/box'})!;
      expect(index.configs, {'@demo/box'});
      expect(index.tabs, {'counter': 'Count'});
      expect(index.items, {'shell': 'Terminal'});
      expect(index.hasRow('@demo/box', 'clock'), isTrue);
      expect(index.hasRow('@demo/cloud', 'clock'), isFalse);
      expect(index.rows, {'@demo/box#clock'});
    }
    for (final broken in ['{', 'null', 5, null, 'x' * 65537, '{"tabs":[]}']) {
      expect(PluginWebIndex.parse(broken, {}), isNull);
    }
  });

  testWidgets('wide view keeps the directory and details in sync', (tester) async {
    await open(tester, const Size(900, 600));
    expect(find.text(appL10n.pluginsChooseTitle), findsOneWidget);
    expect(find.text('@demo/infrastructure'), findsNothing);
    await tester.tap(find.text('@demo/box'));
    await tester.pumpAndSettle();
    expect(find.byType(PluginDetailPane), findsOneWidget);
    expect(find.text('Box component'), findsOneWidget);
    expect(find.text('@demo/cloud'), findsOneWidget);
    await tester.tap(find.text(appL10n.pluginsVersionInfo));
    await tester.pumpAndSettle();
    expect(find.text('1.0.0'), findsOneWidget);
    await tester.tap(find.text('@demo/cloud'));
    await tester.pumpAndSettle();
    expect(find.text('1.0.0'), findsNothing);
    expect(find.text('v2.0.1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone back restores a filtered list and resizing retains its selection', (tester) async {
    await open(tester, const Size(390, 760));
    await tester.enterText(find.byType(EditableText).first, 'rainy');
    await tester.pumpAndSettle();
    expect(find.text('@demo/cloud'), findsNothing);
    await tester.tap(find.text('@demo/box'));
    await tester.pumpAndSettle();
    expect(find.byType(PluginDetailPane), findsOneWidget);
    expect(find.text('rainy'), findsNothing);
    await tester.binding.setSurfaceSize(const Size(860, 430));
    await tester.pumpAndSettle();
    expect(find.text('rainy'), findsOneWidget);
    expect(find.byType(PluginDetailPane), findsOneWidget);
    await tester.binding.setSurfaceSize(const Size(390, 760));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(PluginDetailPane), findsNothing);
    expect(find.text('rainy'), findsOneWidget);
    expect(find.text('@demo/cloud'), findsNothing);
  });

  testWidgets('an unconfirmed list does not allow toggles or details', (tester) async {
    await open(tester, const Size(900, 600), readOnly: true);
    await tester.tap(find.text('@demo/box'));
    await tester.pumpAndSettle();
    expect(find.byType(PluginDetailPane), findsNothing);
    expect(find.byType(Switch), findsNothing);
  });

  testWidgets('a fresh install keeps the catalog in view and opens the optional index settings', (tester) async {
    const package = '@deepseek-ai/dsh-experimental-plugin-market-bundle';
    await open(
      tester,
      const Size(840, 480),
      packages: const [PluginBundle(name: package, official: true, optional: true, enabled: false)],
    );
    expect(find.text(appL10n.pluginsNoThirdParty), findsOneWidget);
    expect(find.text(package).hitTestable(), findsOneWidget);
    await tester.tap(find.text(appL10n.pluginsBrowseMarket));
    await tester.pumpAndSettle();
    expect(find.text(appL10n.pluginsDshDiscover), findsOneWidget);
    await tester.tap(find.text(appL10n.pluginsCustomIndexes));
    await tester.pumpAndSettle();
    expect(find.byType(PluginDetailPane), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  testWidgets('compact width and large text keep the main actions visible', (tester) async {
    await open(tester, const Size(320, 640), scale: 1.8);
    expect(find.byTooltip(appL10n.pluginsRefresh), findsOneWidget);
    await tester.tap(find.text('@demo/box'));
    await tester.pumpAndSettle();
    expect(find.byType(PluginDetailPane), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
