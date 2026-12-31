import 'package:dsh_app/notify/notify_channel.dart';
import 'package:dsh_app/notify/timer_alarms.dart';
import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/core/onboarding_state.dart';
import 'package:dsh_app/state/content/terminal_state.dart';
import 'package:dsh_app/share_code/share_code_state.dart';
import 'package:dsh_app/state/engine/connection_state.dart';
import 'package:dsh_app/state/engine/engine_control.dart';
import 'package:dsh_app/state/engine/runtime_capabilities_state.dart';
import 'package:dsh_app/state/plugins/plugins_state.dart';
import 'package:dsh_app/state/session/read_list_identity.dart';
import 'package:dsh_app/state/engine/hosts_state.dart';
import 'package:dsh_app/state/session/read_list_epoch.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:dsh_app/ui/engine/local_uninstall.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Runtime extends RuntimeBridge {
  @override
  Stream<RuntimeEvent> get events => const Stream.empty();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const runtime = MethodChannel('dsh/runtime');
  const notify = MethodChannel('dsh/notify');

  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    messenger.setMockMethodCallHandler(runtime, null);
    messenger.setMockMethodCallHandler(notify, null);
  });

  ProviderContainer container() => ProviderContainer.test(
    overrides: [
      runtimeBridgeProvider.overrideWithValue(_Runtime()),
      localRuntimeLogsProvider.overrideWithBuild((ref, _) => const []),
      onboardingPrefsProvider.overrideWithBuild((ref, _) => const OnboardingPrefs(loaded: true)),
      settingsProvider.overrideWithBuild((ref, _) => const AppSettings(loaded: true, visualReplies: false)),
    ],
  );

  test('local Office previews require a matching full build in normal mode', () {
    RuntimeStatus status({bool packaged = true, String installed = 'a', String mode = 'normal'}) =>
        RuntimeStatus.fromMap({
          'phase': 'running',
          'installedVersion': installed,
          'bundledVersion': 'a',
          'mode': mode,
          'bundledOfficeKit': packaged,
        });

    expect(status().supportsOfficeKit, isTrue);
    expect(status(mode: 'safe').supportsOfficeKit, isFalse);
    expect(status(packaged: false).supportsOfficeKit, isFalse);
    expect(status(installed: 'b').supportsOfficeKit, isFalse);
    expect(const RuntimeStatus.unknown().supportsOfficeKit, isFalse);
  });

  test('start keeps the selected mode, forwards Android settings and propagates failure', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(runtime, (call) async {
      if (call.method == 'getStatus') return {'phase': 'installed'};
      calls.add(call);
      if (calls.length == 2) throw PlatformException(code: 'start_failed');
      return null;
    });
    final controller = container().read(localRuntimeProvider.notifier);
    await controller.start();
    await expectLater(controller.startIn(EngineMode.safe), throwsA(isA<PlatformException>()));
    expect(calls.map((c) => c.method), ['start', 'start']);
    expect(calls.first.arguments, {'env': {}, 'phoneStorage': false, 'visualReplies': false, 'mode': null});
    expect(calls.last.arguments['mode'], 'safe');
  });

  test('reset forwards the keep list and refreshes without installing', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(runtime, (call) async {
      calls.add(call);
      if (call.method == 'getStatus') return {'phase': calls.length == 1 ? 'installed' : 'notInstalled'};
      return null;
    });
    final c = container();
    await c.read(localRuntimeProvider.notifier).resetKeeping(ResetKeep.suggested);
    expect(calls.map((e) => e.method), ['getStatus', 'reset', 'getStatus']);
    expect(calls[1].arguments, {
      'keep': ['uiAndSkills'],
    });
    expect(c.read(localRuntimeProvider).status.phase, RuntimePhase.notInstalled);
    expect(c.read(readListCredentialEpochProvider), 1);
  });

  test('an unsuccessful Android uninstall restores the previous onboarding choice', () async {
    final c = container();
    var reset = 0;
    messenger.setMockMethodCallHandler(runtime, (call) async {
      if (call.method == 'getStatus') return {'phase': 'installed'};
      if (call.method == 'reset') {
        reset++;
        expect(c.read(onboardingPrefsProvider).localDeclined, isTrue);
        throw PlatformException(code: 'reset_failed');
      }
      throw MissingPluginException();
    });
    await expectLater(LocalUninstall.run(c), throwsA(isA<PlatformException>()));
    expect(c.read(onboardingPrefsProvider).localDeclined, isFalse);
    expect(reset, 1);
  });

  test('safe mode policy and root maintenance still prevent unattended starts', () {
    expect(EngineControl.startsAtLaunch(const RuntimeStatus(phase: RuntimePhase.installed)), isTrue);
    for (final status in const [
      RuntimeStatus(phase: RuntimePhase.error),
      RuntimeStatus(phase: RuntimePhase.installed, rootMaintenanceEnabled: true),
      RuntimeStatus(phase: RuntimePhase.installed, strikes: 2, autoSafe: false),
    ]) {
      expect(EngineControl.startsAtLaunch(status), isFalse);
    }
  });

  test('a saved background preference does not imply that Android granted access', () async {
    final bridge = RuntimeBridge();
    messenger.setMockMethodCallHandler(runtime, (call) async {
      expect(call.method, 'setBackgroundProtection');
      expect(call.arguments, {'locationEnabled': true});
      return {'supported': true, 'locationEnabled': true, 'locationAuthorization': 'notDetermined'};
    });
    final protection = await bridge.setBackgroundProtection(locationEnabled: true);
    expect(protection!.locationEnabled, isTrue);
    expect(protection.locationActive, isFalse);
    expect(protection.locationAuthorization, 'notDetermined');
  });

  test('only an Android action can answer its pending notification', () async {
    final raw = {
      'host': HostRef.local.encode(),
      'group': 'group',
      'key': 'approval',
      'eventId': 'event',
      'decision': 'rejected',
    };
    final action = NotifyAction.fromMap(raw)!;
    expect(action.host, HostRef.local);
    expect(action.decision, ApprovalDecision.reject);
    expect(NotifyAction.fromMap({...raw, 'requestToken': 42}), isNull);
    expect(NotifyAction.fromMap({...raw, 'requestToken': null}), isNull);
    expect(NotifyAction.fromMap({...raw, 'actionId': null}), isNull);
    expect(NotifyAction.fromMap({...raw, 'actionId': 'unknown'}), isNull);
    expect(NotifyAction.fromMap({...raw, 'eventId': ''}), isNull);
    expect(NotifyAction.fromMap({...raw, 'decision': 'other'}), isNull);
    final sent = <MethodCall>[];
    messenger.setMockMethodCallHandler(notify, (call) async {
      sent.add(call);
      return null;
    });
    await NotifyChannel().completeAction(action, NotifyActionResult.handled);
    expect(sent.single.method, 'actionResult');
    expect(sent.single.arguments, {'group': 'group', 'key': 'approval', 'result': 'handled'});
  });

  test('a disabled timer channel explains Android settings once, only while current', () async {
    final alarms = TimerAlarms();
    final calls = <String>[];
    messenger.setMockMethodCallHandler(notify, (call) async {
      calls.add(call.method);
      return {'enabled': false};
    });
    var shown = 0;
    for (final current in [false, true, true]) {
      expect(await alarms.askOnce(current: () => current, explain: () => ++shown == 1), isFalse);
    }
    expect(calls, ['status', 'status', 'status']);
    expect(shown, 1);
  });

  test('a remote that refuses market packages does not affect the local installer', () async {
    final remoteClient = DshClient(DshConnection(Uri.parse('http://127.0.0.1:9101')));
    final localClient = DshClient(DshConnection(Uri.parse('http://127.0.0.1:9102')));
    addTearDown(remoteClient.close);
    addTearDown(localClient.close);
    final remote = HostConnection(client: remoteClient, isLocal: false, kind: HostKind.ssh);
    final local = HostConnection(client: localClient, isLocal: true);
    final c = ProviderContainer.test(
      overrides: [
        localSafeModeProvider.overrideWithValue(false),
        readListLiveConnectionProvider.overrideWithValue(remote),
        activeConnectionProvider.overrideWithValue(AsyncData(remote)),
        localConnectionProvider.overrideWithBuild((ref, _) => local),
        runtimeCapabilitiesProvider.overrideWith(
          (ref) async =>
              const RuntimeCapabilities(plugins: RuntimePluginCapabilities(marketInstall: RuntimeSupport.unsupported)),
        ),
      ],
    );
    await c.read(runtimeCapabilitiesProvider.future);
    expect(c.read(pluginHostProvider)?.canInstall, isFalse);
    final targets = c.read(importTargetsProvider);
    expect(targets.singleWhere((t) => !t.isLocal).canInstall, isFalse);
    expect(targets.singleWhere((t) => t.isLocal).canInstall, isTrue);
  });

  test('the local Android engine offers a PTY, Python and package installation outside rescue mode', () async {
    final client = DshClient(DshConnection(Uri.parse('http://127.0.0.1:9102')));
    addTearDown(client.close);
    final local = HostConnection(client: client, isLocal: true);
    ProviderContainer scope(bool safe) => ProviderContainer.test(
      overrides: [
        localSafeModeProvider.overrideWithValue(safe),
        readListLiveConnectionProvider.overrideWithValue(local),
        activeConnectionProvider.overrideWithValue(AsyncData(local)),
        localConnectionProvider.overrideWithBuild((ref, _) => local),
      ],
    );
    final c = scope(false);
    final caps = await c.read(runtimeCapabilitiesProvider.future);
    expect(caps?.plugins.bundled, RuntimeSupport.supported);
    expect(caps?.shell.pty, RuntimeSupport.supported);
    expect(caps?.shell.kind, RuntimeShellKind.system);
    expect(caps?.python, RuntimeSupport.supported);
    expect(caps?.nodeScripts, RuntimeNodeScripts.process);
    expect(c.read(pluginHostProvider)?.canInstall, isTrue);
    expect(c.read(importTargetsProvider).single.canInstall, isTrue);
    expect(c.read(showTerminalProvider), isTrue);
    expect(c.read(terminalBackendProvider('chat'))?.supported, isTrue);
    final rescue = scope(true);
    expect((await rescue.read(runtimeCapabilitiesProvider.future))?.shell.pty, RuntimeSupport.unsupported);
    expect(rescue.read(pluginHostProvider)?.canInstall, isFalse);
    expect(rescue.read(importTargetsProvider).single.canInstall, isFalse);
    expect(rescue.read(showTerminalProvider), isFalse);
    expect(rescue.read(terminalBackendProvider('chat'))?.supported, isFalse);
    const error = DshRemoteException('plugin-manager/install-unavailable', 'not packaged');
    expect(describePluginError(error).kind, PluginFailureKind.unsupported);
  });

  test('a capable remote keeps its own terminal and market when local imports are disabled', () async {
    final remoteClient = DshClient(DshConnection(Uri.parse('http://127.0.0.1:9101')));
    final localClient = DshClient(DshConnection(Uri.parse('http://127.0.0.1:9102')));
    addTearDown(remoteClient.close);
    addTearDown(localClient.close);
    final remote = HostConnection(client: remoteClient, isLocal: false, kind: HostKind.ssh);
    final local = HostConnection(client: localClient, isLocal: true);
    final c = ProviderContainer.test(
      overrides: [
        localSafeModeProvider.overrideWithValue(true),
        readListLiveConnectionProvider.overrideWithValue(remote),
        activeConnectionProvider.overrideWithValue(AsyncData(remote)),
        localConnectionProvider.overrideWithBuild((ref, _) => local),
        runtimeCapabilitiesProvider.overrideWith(
          (ref) async =>
              const RuntimeCapabilities(plugins: RuntimePluginCapabilities(marketInstall: RuntimeSupport.supported)),
        ),
      ],
    );
    await c.read(runtimeCapabilitiesProvider.future);
    expect(c.read(pluginHostProvider)?.canInstall, isTrue);
    final targets = c.read(importTargetsProvider);
    expect(targets.singleWhere((t) => !t.isLocal).canInstall, isTrue);
    expect(targets.singleWhere((t) => t.isLocal).canInstall, isFalse);
    expect(c.read(showTerminalProvider), isTrue);
    expect(c.read(terminalBackendProvider('chat'))?.supported, remoteClient.supportsTerminals);
  });

  test('saved Android keys and privacy choices survive loading settings', () async {
    SharedPreferences.setMockInitialValues({'phone_storage': false, 'hardware_enter_sends': true});
    FlutterSecureStorage.setMockInitialValues({'deepseek_api_key': 'fixture', 'provider_key_local': 'example'});
    final c = ProviderContainer.test();
    await c.read(settingsProvider.notifier).ready;
    final settings = c.read(settingsProvider);
    expect(settings.loaded, isTrue);
    expect(settings.apiKey, 'fixture');
    expect(settings.customProviderIds, contains('local'));
    expect(settings.phoneStorage, isFalse);
    expect(settings.hardwareEnterSends, isTrue);
  });
}
