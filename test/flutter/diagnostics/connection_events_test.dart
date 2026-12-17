import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:dsh_app/diagnostics/connection_events.dart';
import 'package:dsh_app/diagnostics/diagnostics_bundle.dart';
import 'package:dsh_app/diagnostics/diagnostics_channel.dart';
import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const lost = {
    'at': 1000,
    'mode': 'shizuku',
    'phase': 'disconnect',
    'outcome': 'closed',
    'reason': 'binderDied',
  };

  test('connection history retains only the newest 40 recognized records', () {
    final events = diagnosticConnectionEvents([for (var i = 1; i <= 45; i++) {...lost, 'at': i}]);
    expect(events, hasLength(40));
    expect(events.first['at'], 6);
    expect(events.last['at'], 45);
    expect(diagnosticConnectionEvents([
      for (final key in lost.keys) {...lost, key: 'PRIVATE'},
      {...lost, 'at': -1},
      {...lost, 'at': 253402300800000},
    ]), isEmpty);
  });

  test('the ZIP separates connection history from model events and never includes the raw trace', () {
    final snapshot = DiagnosticsSnapshot(
      at: DateTime.utc(2026, 12, 17),
      status: const RuntimeStatus(phase: RuntimePhase.running),
      settings: const AppSettings(),
      native: NativeDiagnostics.fromMap({
        'evidence': {
          'availability': {'connectionEvents': 'available'},
          'connectionEvents': [
            {...lost, 'message': 'PRIVATE_BODY', 'taskId': 'PRIVATE_ID'},
            {...lost, 'reason': 'PRIVATE_EXCEPTION'},
            {...lost, 'at': 1500, 'phase': 'recover', 'reason': 'keepDisabled', 'outcome': 'skipped'},
          ],
        },
      }),
    );
    final zip = ZipDecoder().decodeBytes(DiagnosticsBundle.build(snapshot), verify: true);
    final content = {for (final file in zip.files) if (file.isFile) file.name: utf8.decode(file.content)};
    final phone = jsonDecode(content['phone/connections.json']!) as Map;
    expect(phone['events'], hasLength(2));
    expect(phone['events'].first, lost);
    expect(content['README.txt'], contains('binderDied'));
    expect(content['README.txt'], contains('keepDisabled'));
    expect(content['model/events.json'], isNot(contains('binderDied')));
    expect(content.values.join(), isNot(contains('PRIVATE_')));
  });
}
