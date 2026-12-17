import '../l10n/l10n.dart';
import '../state/chat/turn_failure_text.dart';
import './connection_events.dart';

/// Only consume records already rebuilt by diagnosticEvidenceFacts. Descriptions
/// are generated here, never persisted or supplied by an adapter.
String modelEventDetail(Map<String, Object?> event) {
  final t = appL10n;
  final code = event['code'] as String?;
  final outcome = event['outcome'];
  final reason = switch (code) {
    'AUTH' when event['status'] == 403 => t.chatErrForbidden,
    'UNKNOWN_MODEL' => t.stateChatModelUnavailable,
    'MISSING_CREDENTIAL' => t.diagnosticIndexNoAccess,
    'session/model-unavailable' || 'session/provider-models-unavailable' => t.stateChatModelUnavailable,
    'session/writer-held' => t.stateChatWriterHeld,
    'session/agent-busy' => t.stateChatAgentBusy,
    'session/attachment-invalid' => t.stateChatAttachmentInvalid,
    'MODEL_DOES_NOT_SUPPORT_IMAGES' => t.stateChatImageModelRequired,
    'CARRIER_LOST' || 'CARRIER_REFUSED' || 'CLOSED' => t.chatDisconnected,
    'UNKNOWN' || null => t.diagnosticIndexUnknown,
    _ => turnFailureText(code),
  };
  return switch (outcome) {
    'scheduled' => '${t.diagnosticIndexRetryScheduled}: $reason',
    'started' => t.diagnosticIndexRetryStarted,
    'confirmed' => t.diagnosticIndexSwitchConfirmed,
    'defaultNotSaved' => t.engineModelDefaultSaveFailed,
    'accepted' => t.diagnosticIndexContinueAccepted,
    'completed' => event['retryStarted'] == true ? t.diagnosticIndexRecovered : t.commonCompleted,
    'stopped' => t.commonStopped,
    'unknown' => t.diagnosticIndexNoReplay,
    _ => switch (event['stage']) {
      'selection' => '${t.stateChatModelSwitchFailed}: $reason',
      'manualRetry' => '${t.diagnosticIndexContinueFailed}: $reason',
      'attachment' => '${t.stateAttachmentUploadFailed}: $reason',
      'prompt' => '${t.stateSendFailed}: $reason',
      _ => reason,
    },
  };
}

String diagnosticIndex({
  required DateTime at,
  required List<Map<String, Object?>> models,
  required List<Map<String, Object?>> connections,
  required Map<String, Object?> availability,
  required bool phoneAvailable,
  required String phase,
}) {
  final t = appL10n;
  final out = StringBuffer()
    ..writeln('${t.diagnosticIndexTitle}   ${at.toUtc().toIso8601String()}')
    ..writeln(t.diagnosticIndexTime)
    ..writeln();
  void latest(List<Map<String, Object?>> events, String key) {
    if (availability[key] != 'available') out.writeln(t.diagnosticIndexMissing);
    if (events.isEmpty && availability[key] == 'available') out.writeln(t.diagnosticIndexEmpty);
    for (final e in events.skip(events.length > 3 ? events.length - 3 : 0)) {
      final timestamp = e['at'] as int;
      if (timestamp < 0 || timestamp > 253402300799999) continue;
      final stamp = DateTime.fromMillisecondsSinceEpoch(timestamp, isUtc: true).toIso8601String();
      final summary = key == 'modelEvents'
          ? [
              '${e['stage']}/${e['outcome']}',
              if (e['code'] != null) e['code'],
              if (e['status'] != null) 'HTTP ${e['status']}',
              if (e['retry'] != null) '#${e['retry']}',
              modelEventDetail(e),
            ].join('  ')
          : "${e['mode']}  ${e['phase']}/${e['outcome']}  ${e['reason']}  ${diagnosticConnectionReason(e['reason'])}";
      out.writeln('  $stamp  $summary');
    }
  }

  out.writeln('model/events.json   ${t.diagnosticIndexModels}');
  latest(models, 'modelEvents');
  out.writeln(t.diagnosticIndexFallback);
  out.writeln();
  out.writeln('phone/status.json + phone/connections.json   ${t.diagnosticIndexPhone}');
  if (!phoneAvailable) out.writeln('phone/status.json: ${t.diagnosticIndexMissing}');
  latest(connections, 'connectionEvents');
  out.writeln();
  out.writeln('runtime/status.json   ${t.diagnosticIndexRuntime}  (phase: $phase)');
  out.writeln('app/   ${t.diagnosticIndexApp}');
  if (availability['appErrors'] != 'available' || availability['processExits'] == 'unavailable') {
    out.writeln(t.diagnosticIndexMissing);
  }
  return out.toString();
}
