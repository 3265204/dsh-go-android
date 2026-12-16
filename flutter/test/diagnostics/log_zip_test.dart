import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:dsh_app/diagnostics/app_error_log.dart';
import 'package:dsh_app/diagnostics/diagnostics_bundle.dart';
import 'package:dsh_app/diagnostics/diagnostics_export.dart';
import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/content/artifacts.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:dsh_app/ui/settings/diagnostics_page.dart';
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
    return 'Download/DSH-Go/$name';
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
        engineLog: [
          '[mono=100ms] [dsh-app] launch method: proot',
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
    expect(destination, 'Download/DSH-Go/dsh-go-diagnostics-20261216-010203.zip');
    expect(steps, [DiagnosticsStep.collecting, DiagnosticsStep.packing, DiagnosticsStep.saving]);
    final zip = ZipDecoder().decodeBytes(await files.target!.readAsBytes(), verify: true);
    final content = {for (final file in zip.files) file.name: utf8.decode(file.content)};
    final joined = content.values.join('\n');
    for (final secret in ['127.0.0.1', 'raw-login-token', 'private-api-key', 'unredacted-value', _payload]) {
      expect(joined, isNot(contains(secret)), reason: secret);
    }
    expect(content, containsPair('engine.log', contains('launch method: proot')));
    expect(content, containsPair('failure.log', contains('DSH exited with code 1')));
    expect(content['app-errors.json'], contains('package:dsh_app/ui/example.dart:12:10'));
    expect(jsonDecode(content['crash.json']!)['latest']['kind'], 'startupFailed');
    expect(content.keys, isNot(contains('system-ime.json')));
  });

  test('copied summary says whether local runtime is ready, not its address or error text', () {
    const status = RuntimeStatus(
      phase: RuntimePhase.running,
      baseUrl: _url,
      token: 'raw-login-token',
      error: _payload,
      launchFailureReason: _url,
    );
    final summary = DiagnosticsPage.report(
      runtime: const LocalRuntimeState(status: status),
      settings: _settings,
      logLines: 3,
    );
    expect(summary['connection'], 'local_ready');
    final json = jsonEncode(summary);
    expect(json, isNot(contains('baseUrl')));
    expect(json, isNot(contains('127.0.0.1')));
    expect(json, isNot(contains('raw-login-token')));
    expect(json, isNot(contains(_payload)));
    expect(json, isNot(contains('private-api-key')));
  });
}
