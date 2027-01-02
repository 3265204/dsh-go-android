import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/account/account_state.dart';
import 'package:dsh_app/state/account/balance_state.dart';
import 'package:dsh_app/state/plugins/ask_ai.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:dsh_app/ui/features/permission_page.dart';
import 'package:dsh_app/ui/plugins/plugins_screen.dart';
import 'package:dsh_app/ui/settings/index/settings_pages.dart';
import 'package:dsh_app/ui/settings/diagnostics_page.dart';
import 'package:dsh_app/ui/settings/privacy_page.dart';
import 'package:dsh_app/ui/engine/diagnostics_export_card.dart';
import 'package:dsh_app/ui/shell/page_frame.dart';
import 'package:dsh_app/ui/settings/media_settings_page.dart';
import 'package:dsh_app/ui/settings/search/settings_search.dart';
import 'package:dsh_app/ui/settings/settings_screen.dart';
import 'package:dsh_app/ui/settings/settings_widgets.dart';
import 'package:dsh_app/ui/settings/system_access_page.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _show(WidgetTester tester, Widget page, {Size size = const Size(420, 4200), double scale = 1}) async {
  SharedPreferences.setMockInitialValues({});
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        askAiAvailableProvider.overrideWithValue(true),
        accountProvider.overrideWithBuild((ref, notifier) => const AccountState(phase: AccountPhase.signedOut)),
        settingsProvider.overrideWithBuild((ref, notifier) => const AppSettings()),
        balanceProvider.overrideWithBuild((ref, notifier) => const BalanceState()),
        accountWalletBalanceProvider.overrideWithValue(null),
        localRuntimeProvider.overrideWithBuild((ref, notifier) => const LocalRuntimeState()),
      ],
      child: MaterialApp(
        theme: buildLightTheme(),
        builder: (context, child) =>
            MediaQuery.withClampedTextScaling(minScaleFactor: scale, maxScaleFactor: scale, child: child!),
        home: page,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Each native Android hub search result has one row under its advertised heading', (tester) async {
    await _show(tester, const SettingsScreen());
    for (final spot in SettingsIndex.on(SettingsPageId.hub)) {
      if (spot.opens != null && !SettingsIndex.page(spot.opens!).row) continue;
      final row = find.byKey(SpotKey(spot.id));
      expect(row, findsOneWidget, reason: spot.id);
      final section = tester.widget<SettingsSection>(find.ancestor(of: row, matching: find.byType(SettingsSection)));
      expect(section.title, spot.group?.call(appL10n), reason: spot.id);
    }
    expect(find.text(appL10n.hubSettingsEngine), findsOneWidget);
    expect(find.text(appL10n.featuresPermissionsSubtitle), findsOneWidget);
    expect(find.text(appL10n.hubSettingsSystemAccessHint), findsOneWidget);
  });

  testWidgets('the hub mounts rows incrementally and reuses fixed rows on the return trip', (tester) async {
    await _show(tester, const SettingsScreen(), size: const Size(360, 720));
    final position = tester.widget<CustomScrollView>(find.byType(CustomScrollView)).controller!.position;
    final first = find.byKey(SpotKey(SettingsIndex.entry(SettingsPageId.models).id));
    final last = find.byKey(SpotKey(SettingsIndex.entry(SettingsPageId.about).id));
    final initial = tester.element(first);
    expect(last, findsNothing);

    var rows = 0;
    final previous = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      if (element.widget is SettingsTile) rows++;
      previous?.call(element, builtOnce);
    };
    try {
      var coldRows = 0;
      for (var i = 0; i < 100 && position.pixels < position.maxScrollExtent; i++) {
        rows = 0;
        position.jumpTo((position.pixels + 24).clamp(0.0, position.maxScrollExtent));
        await tester.pump(const Duration(milliseconds: 8));
        expect(rows, lessThanOrEqualTo(1), reason: 'one row, not the entire group');
        coldRows += rows;
      }
      expect(coldRows, greaterThan(0));
      expect(last.hitTestable(), findsOneWidget);
      rows = 0;
      for (var i = 0; i < 100 && position.pixels > 0; i++) {
        position.jumpTo((position.pixels - 24).clamp(0.0, position.maxScrollExtent));
        await tester.pump(const Duration(milliseconds: 8));
      }
      expect(rows, 0);
      expect(tester.element(first), same(initial));
      expect(first.hitTestable(), findsOneWidget);
    } finally {
      debugOnRebuildDirtyWidget = previous;
    }
  });

  testWidgets('A native help search reaches the last group at 320dp and 180% text', (tester) async {
    await _show(tester, spotPage(Spots.askAi), size: const Size(320, 640), scale: 1.8);
    expect(tester.takeException(), isNull);
    expect(find.byKey(SpotKey(Spots.askAi.id)).hitTestable(), findsOneWidget);
    expect(find.text(appL10n.hubSettingsHelpHint), findsOneWidget);
  });

  testWidgets('The assistant row reads the system choice at launch and on resume', (tester) async {
    const channel = MethodChannel('dsh/app');
    final messenger = tester.binding.defaultBinaryMessenger;
    bool? selected = true;
    var canOpen = true;
    var opens = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'isDefaultAssistant') return selected;
      if (call.method == 'openAssistantSettings') {
        opens++;
        return canOpen;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    Future<void> resume() async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
    }

    await _show(tester, spotPage(Spots.assistant), size: const Size(320, 640), scale: 1.8);
    final row = find.byKey(SpotKey(Spots.assistant.id));
    expect(find.text(appL10n.hubSettingsAssistantActive), findsOneWidget);
    selected = false;
    await resume();
    expect(find.text(appL10n.hubSettingsAssistantHint), findsOneWidget);
    await tester.tap(row);
    await resume();
    expect(opens, 1);
    expect(find.text(appL10n.hubSettingsAssistantActive), findsNothing);

    selected = true;
    await resume();
    expect(find.text(appL10n.hubSettingsAssistantActive), findsOneWidget);
    selected = null;
    await resume();
    expect(find.text(appL10n.hubSettingsAssistantHint), findsOneWidget);

    canOpen = false;
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text(appL10n.hubSettingsAssistantFailed), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Diagnostics only shows the two ZIP actions', (tester) async {
    await _show(tester, const DiagnosticsPage(), size: const Size(320, 640), scale: 1.8);
    expect(find.text(appL10n.phoneDiagnosticsSave), findsOneWidget);
    expect(find.text(appL10n.phoneDiagnosticsShare), findsOneWidget);
    expect(find.text('DSH'), findsNothing);
    expect(find.text('Node.js'), findsNothing);
    expect(find.text('API Key'), findsNothing);
    expect(find.text(appL10n.phoneDeveloperOptions), findsNothing);
    final page = tester.widget<AppPage>(find.byType(AppPage));
    final list = page.slivers.single as SliverList;
    expect(list.delegate.estimatedChildCount, 1);
    final actions = find.descendant(of: find.byType(DiagnosticsExportCard), matching: find.byType(SettingsTile));
    expect(actions, findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Privacy and sharing does not repeat the local OCR control or disclosure', (tester) async {
    await _show(tester, const PrivacyPage());
    expect(find.text(appL10n.phoneLocalOcrTitle), findsNothing);
    expect(find.textContaining(appL10n.phoneLocalOcrDisclosure), findsNothing);
  });

  test('Aliases and ambiguous searches lead to the right settings, not a similarly named page', () {
    final index = SettingsSearchIndex(
      spots: SettingsIndex.spots,
      features: const [],
      zh: lookupL10n(AppLocale.zhCN),
      en: lookupL10n(AppLocale.en),
    );
    SettingSpot first(String query) => index.search(query).first.spot!;
    expect(first('OCR'), Spots.phoneLocalOcr);
    expect(first('OCR').page, SettingsPageId.phone);
    expect(first('API Key').opens, SettingsPageId.account);
    expect(first('联网搜索 API Key'), Spots.webSearchKey);
    expect(first('Web search API key'), Spots.webSearchKey);
    expect(first('无障碍').opens, SettingsPageId.systemAccess);
    expect(first('手机助手'), Spots.assistant);
    expect(first('长按电源键'), Spots.assistant);
    expect(first('side button'), Spots.assistant);
    expect(first('语音输入'), Spots.assistantVoice);
    expect(first('语音模式'), Spots.assistantVoice);
    expect(first('SenseVoice'), Spots.assistantVoice);
    expect(first('完全权限').opens, SettingsPageId.permission);
    expect(first('个性化').opens, SettingsPageId.personalization);
    expect(first('问 AI'), Spots.askAi);
    expect(first('安装插件'), Spots.pluginsMarket);
    expect((spotPage(first('插件市场')) as PluginsScreen).initialTab, PluginsTab.market);
    expect((settingsPageForLink('plugins') as PluginsScreen).initialTab, PluginsTab.installed);
    expect(settingsPageForLink('media'), isA<MediaSettingsPage>());
    expect(settingsPageForLink('system-permissions'), isA<SystemAccessPage>());
    expect((settingsPageForLink('permission', sessionId: 'here') as PermissionPage).sessionId, 'here');
    expect(SettingsIndex.path(first('API Key'), appL10n), [appL10n.commonSettings]);
    expect(SettingsIndex.path(Spots.webSearchKey, appL10n), [
      appL10n.commonSettings,
      appL10n.hubGroupCapabilities,
      appL10n.engineSearchTitle,
    ]);
  });
}
