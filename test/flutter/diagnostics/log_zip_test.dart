import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:dsh_app/diagnostics/app_error_log.dart';
import 'package:dsh_app/diagnostics/diagnostics_bundle.dart';
import 'package:dsh_app/diagnostics/diagnostics_export.dart';
import 'package:dsh_app/diagnostics/diagnostics_channel.dart';
import 'package:dsh_app/phone/phone_channel.dart';
import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/state/content/artifacts.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:flutter_test/flutter_test.dart';

const _url = 'http://127.0.0.1:3080/?token=raw-login-token';
const _payload = 'PRIVATE_TRANSCRIPT_CANARY';
const _settings = AppSettings(apiKey: 'private-api-key');

class _LocalFileSaver extends FilesChannel {
  File? target;

  @override
  Future<String> saveToDownloads(String hostPath, {required String name, required String mime}) async {
    expect(mime, 'application/zip');
    await File(hostPath).copy(target!.path);
    return 'Download/DSH-Android/$name';
  }
}

void main() {
  test('save creates a real local ZIP without opening Share or over-collecting', () async {
    final dir = await Directory.systemTemp.createTemp('dsh-log-export-');
    addTearDown(() => dir.delete(recursive: true));
    final files = _LocalFileSaver()..target = File('${dir.path}/copied.zip');
    final steps = <DiagnosticsStep>[];
    final at = DateTime.utc(2026, 12, 16, 1, 2, 3);
    final exporter = DiagnosticsExporter(
      cacheRoot: () async => dir,
      files: files,
      clock: () => at,
      share: (_) async => throw StateError('save must not open Share'),
      collect: (time) async => DiagnosticsSnapshot(
        at: time,
        status: RuntimeStatus(
          phase: RuntimePhase.running,
          abi: 'arm64-v8a',
          dshVersion: '1.2.3',
          nodeVersion: '22.0.0',
          launchFailureReason: _url,
          baseUrl: _url,
          token: 'raw-login-token',
          error: _payload,
          failure: RuntimeFailure(
            kind: FailureKind.startupFailed,
            at: time,
            exitCode: 1,
            summary: 'Exception: $_payload',
          ),
        ),
        settings: _settings,
        native: const NativeDiagnostics(app: {'versionName': '1.0.1'}, evidence: {
          'availability': {'modelEvents': 'available', 'connectionEvents': 'available'},
          'modelEvents': [
            {'at': 1, 'stage': 'hostRetry', 'outcome': 'scheduled', 'code': 'RATE_LIMIT', 'status': 429,
              'retry': 1, 'message': _payload, 'url': _url},
            {'at': 2, 'stage': 'turn', 'outcome': 'failed', 'code': 'TIMEOUT', 'message': _payload},
          ],
          'connectionEvents': [
            {'at': 1, 'mode': 'shizuku', 'phase': 'disconnect', 'reason': 'binderDied',
             'outcome': 'closed', 'token': _payload, 'url': _url},
          ],
        }),
        phone: const PhoneStatus(
          enabled: true, bridgeListening: true,
          background: PhoneBackgroundStatus(
            mode: PhoneBackgroundMode.shizuku, ready: true, reason: _payload,
            shizuku: ShizukuStatus(running: true, granted: true),
            privileged: PhonePrivilegedStatus(mode: PhonePrivilegedMode.shizuku, ready: false, reason: _payload),
          ),
          task: PhoneTaskStatus(sessionId: _payload, runId: _payload, app: _payload),
        ),
        engineLog: [
          '[mono=100ms] [dsh-app] launch method: native',
          '[mono=110ms] [dsh-app] DSH is listening at $_url',
          '[mono=111ms] [dsh-app] launching KEY=private-api-key',
          '{"role": "user", "content": "$_payload"}',
        ],
        failureLog: [
          '[mono=120ms] [dsh-app] start failed: Authorization: Bearer unredacted-value',
          '[mono=125ms] [dsh-app] DSH exited with code 1',
        ],
        appErrors: [
          AppErrorRecord(
            at: time,
            source: AppErrorSource.flutter,
            message: _payload,
            stack: '#0 (package:dsh_app/ui/example.dart:12:10)\n$_payload',
          ),
        ],
      ),
    );

    final destination = await exporter.saveToDownloads(onStep: steps.add);
    expect(destination, 'Download/DSH-Android/dsh-android-diagnostics-20261216-010203.zip');
    expect(steps, [DiagnosticsStep.collecting, DiagnosticsStep.packing, DiagnosticsStep.saving]);
    final zip = ZipDecoder().decodeBytes(await files.target!.readAsBytes(), verify: true);
    final content = {for (final file in zip.files) if (file.isFile) file.name: utf8.decode(file.content)};
    final joined = content.values.join('\n');
    for (final secret in ['127.0.0.1', 'raw-login-token', 'private-api-key', 'unredacted-value', _payload]) {
      expect(joined, isNot(contains(secret)), reason: secret);
    }
    expect(content, containsPair('runtime/engine.log', contains('launch method: native')));
    expect(content, containsPair('runtime/failure.log', contains('DSH exited with code 1')));
    expect(content['app/errors.json'], contains('package:dsh_app/ui/example.dart:12:10'));
    expect(jsonDecode(content['runtime/crash.json']!)['latest']['kind'], 'startupFailed');
    final summary = jsonDecode(content['app/summary.json']!) as Map<String, dynamic>;
    expect(content.keys.where((name) => !name.contains('/')), ['README.txt']);
    expect(content.keys, unorderedEquals([
      'README.txt', 'app/summary.json', 'app/settings.json', 'app/evidence.json', 'app/errors.json',
      'runtime/status.json', 'runtime/engine.log', 'runtime/failure.log', 'runtime/crash.json',
      'model/events.json', 'phone/status.json', 'phone/connections.json',
    ]));
    expect(content['README.txt'], contains('RATE_LIMIT'));
    expect(content['README.txt'], contains('请求太频繁'));
    expect(content['README.txt'], contains('模型响应超时'));
    expect(content['README.txt'], contains('binderDied'));
    expect(content['model/events.json'], isNot(contains('binderDied')));
    expect(content['phone/connections.json'], isNot(contains('RATE_LIMIT')));
    expect(content['app/evidence.json'], isNot(contains('modelEvents')));
    expect(summary['app']['version'], '1.0.1');
    expect(summary, isNot(contains('evidence')));
    final phone = jsonDecode(content['phone/status.json']!);
    expect(phone['background']['shizuku']['running'], isTrue);
    expect(phone['background']['shizuku']['granted'], isTrue);
    expect(phone['background']['ready'], isFalse);
    expect(summary, isNot(contains('runtime')));
    final runtime = jsonDecode(content['runtime/status.json']!);
    expect(runtime['connection'], 'local_ready');
    expect(runtime['runtime'], containsPair('abi', 'arm64-v8a'));
    expect(runtime['runtime'], containsPair('dshVersion', '1.2.3'));
    expect(runtime['runtime'], containsPair('nodeVersion', '22.0.0'));
    expect(runtime['runtime'], isNot(contains('baseUrl')));
    expect(content.keys, isNot(contains('system-ime.json')));
  });

  test('empty runtime keeps every directory and missing native storage falls back to safe process records', () {
    final bytes = DiagnosticsBundle.build(DiagnosticsSnapshot(
      at: DateTime.utc(2026),
      status: const RuntimeStatus(phase: RuntimePhase.running),
      settings: _settings,
      recentModelEvents: const [
        {'at': 1, 'stage': 'turn', 'outcome': 'failed', 'code': 'RATE_LIMIT', 'message': _payload},
      ],
    ));
    final zip = ZipDecoder().decodeBytes(bytes, verify: true);
    final content = {for (final file in zip.files) if (file.isFile) file.name: utf8.decode(file.content)};
    expect(content.keys, unorderedEquals([
      'README.txt', 'app/summary.json', 'app/settings.json', 'runtime/status.json',
      'model/events.json', 'phone/status.json', 'phone/connections.json',
    ]));
    final model = jsonDecode(content['model/events.json']!);
    expect(model['source'], 'process');
    expect(model['availability'], 'unavailable');
    expect(model['events'].single['code'], 'RATE_LIMIT');
    expect(jsonDecode(content['phone/status.json']!), {'available': false});
    expect(content.values.join(), isNot(contains(_payload)));
  });
}
