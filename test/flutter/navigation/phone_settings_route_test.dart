import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/plugins/native/native_state.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/core/android_features.dart';
import 'package:dsh_app/state/engine/connection_state.dart';
import 'package:dsh_app/state/engine/hosts_state.dart';
import 'package:dsh_app/state/phone/phone_state.dart';
import 'package:dsh_app/state/plugins/ask_ai.dart';
import 'package:dsh_app/state/plugins/features_state.dart';
import 'package:dsh_app/state/session/session_modes.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:dsh_app/ui/app_navigation.dart';
import 'package:dsh_app/ui/chat/widgets/plus_panel.dart';
import 'package:dsh_app/ui/phone/phone_control_screen.dart';
import 'package:dsh_app/ui/settings/index/spot_anchor.dart';
import 'package:dsh_app/ui/settings/index/spots.dart';
import 'package:dsh_app/ui/settings/search/settings_search.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _session = 'settings-test-session';

class _Phone extends PhoneController {
  @override
  PhoneState build() => const PhoneState(
    status: PhoneStatus(
      enabled: true,
      a11y: PhoneA11yStatus(enabled: true),
      notifications: true,
    ),
    loaded: true,
    policies: PhonePolicies(),
    disclosureAccepted: true,
  );

  @override
  Future<bool> refresh() async => true;

}

Future<void> _show(
  WidgetTester tester,
  Widget home, {
  bool connected = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  final client = connected
      ? DshClient(DshConnection(Uri.parse('http://127.0.0.1')))
      : null;
  if (client != null) addTearDown(client.close);
  await tester.binding.setSurfaceSize(const Size(420, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        operatingSystemProvider.overrideWithValue('android'),
        activeHostProvider.overrideWithBuild((ref, _) => HostRef.local),
        activeConnectionProvider.overrideWithValue(
          AsyncData(
            client == null
                ? null
                : HostConnection(client: client, isLocal: true),
          ),
        ),
        localRuntimeProvider.overrideWithBuild(
          (ref, _) => const LocalRuntimeState(),
        ),
        settingsProvider.overrideWithBuild((ref, _) => const AppSettings()),
        phoneProvider.overrideWith(() => _Phone()),
        phoneBlockerProvider.overrideWithValue(null),
        nativeComposerToolsProvider.overrideWithValue(const []),
        askAiAvailableProvider.overrideWithValue(false),
        sessionModesProvider(_session)
            .overrideWithValue(const SessionModes(preset: 'default')),
        permissionStateProvider(_session).overrideWith(
          (ref) async => const PermissionState(
            options: [
              PermissionOption('default', 'Default'),
              PermissionOption('danger-full-access', 'Full access'),
            ],
            hostDefault: 'default',
            current: 'default',
            defaultRevision: 1,
          ),
        ),
      ],
      child: MaterialApp(theme: buildLightTheme(), home: home),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test(
    'old search terms resolve to the single Phone Control confirmation row',
    () {
      final index = SettingsSearchIndex(
        spots: SettingsIndex.spots,
        features: const [],
        zh: lookupL10n(AppLocale.zhCN),
        en: lookupL10n(AppLocale.en),
      );
      for (final query in ['手机操控确认', '手机控制确认', 'Phone control confirmation']) {
        expect(index.search(query).map((hit) => hit.spot), [
          Spots.phoneConfirm,
        ], reason: query);
      }
      expect(
        SettingsIndex.on(SettingsPageId.permission).map((spot) => spot.id),
        ['permission-current', 'permission-default', 'phone-files'],
      );
      expect(SettingsIndex.androidOnlyLink('phone-confirm'), isTrue);
      expect(SettingsIndex.ohosLink('phone-confirm'), 'permission');
    },
  );

  testWidgets(
    'the confirmation link explains all three chat permission mappings',
    (tester) async {
      final spot = Spots.phoneConfirm;
      final destination = pageForId(spot.link!, null) as SpotFocus;
      expect(destination.target, spot.id);
      expect(destination.child, isA<PhoneControlScreen>());

      await _show(tester, destination);
      final row = find.byKey(SpotKey(spot.id));
      expect(row.hitTestable(), findsOneWidget);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.text(appL10n.phoneConfirmAsk), findsWidgets);
      expect(find.text(appL10n.phoneConfirmSilent), findsOneWidget);
      expect(find.text(appL10n.phoneConfirmByApp), findsOneWidget);
      expect(find.text(appL10n.phoneConfirmByAppHint), findsOneWidget);
      expect(find.text(appL10n.phoneConfirmSilentHint), findsOneWidget);
      expect(PhoneConfirmMode.values, hasLength(3));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AI permissions retains conversation presets and file access, not phone confirmation',
    (tester) async {
      await _show(tester, pageForId('permission', _session)!, connected: true);
      expect(find.byKey(SpotKey(Spots.permissionCurrent.id)), findsOneWidget);
      expect(find.byKey(SpotKey(Spots.permissionDefault.id)), findsOneWidget);
      expect(find.byKey(SpotKey(Spots.phoneFiles.id)), findsOneWidget);
      expect(
        find.byKey(const SpotKey('permission-phone-confirm')),
        findsNothing,
      );
      expect(find.byKey(SpotKey(Spots.phoneConfirm.id)), findsNothing);
    },
  );

  testWidgets(
    'the chat plus panel opens session permissions, not a phone confirmation editor',
    (tester) async {
      await _show(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showPlusPanel(context, sessionId: _session),
              child: const Text('+'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('+'));
      await tester.pumpAndSettle();
      expect(find.text(appL10n.phoneControlTitle), findsNothing);
      expect(find.text(appL10n.phoneConfirmTitle), findsNothing);
      expect(find.text(appL10n.hubSessionPlanMode), findsOneWidget);
      await tester.tap(find.text(appL10n.featuresPermissions));
      await tester.pumpAndSettle();
      expect(find.byType(SessionPermissionPage), findsOneWidget);
      expect(find.text(appL10n.phoneConfirmTitle), findsNothing);
    },
  );
}
