import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:dsh_client/dsh_client.dart';

/// Never persist an adapter's message, route, payload, request ID or arbitrary
/// code. Android enforces the same vocabulary at the disk boundary.
const _codes = {
  'AUTH',
  'INVALID_CREDENTIAL',
  'MISSING_CREDENTIAL',
  'QUOTA',
  'ACCOUNT_QUOTA',
  'SIWC_SIGN_IN_REQUIRED',
  'subscription_sharing_usage_limit_exceeded',
  'RATE_LIMIT',
  'CONTEXT_WINDOW_EXCEEDED',
  'SERVER',
  'TIMEOUT',
  'TRANSPORT',
  'EMPTY_RESPONSE',
  'CLIENT_UPGRADE_REQUIRED',
  'MODEL_UNSUPPORTED',
  'UNSUPPORTED_REASONING_EFFORT',
  'MODEL_DOES_NOT_SUPPORT_IMAGES',
  'session/model-unavailable',
  'session/provider-models-unavailable',
  'session/writer-held',
  'session/agent-busy',
  'session/attachment-invalid',
  'INVALID_TOOL_ARGUMENTS',
  'STREAM_CLOSED',
  'MALFORMED_RESPONSE',
  'PI_AI_ERROR',
  'INVALID_RESPONSE',
  'INVALID_REQUEST',
  'UNKNOWN_MODEL',
  'NO_ADAPTER',
  'MODEL_SWITCH_COMPACTION_FAILED',
  'CONTENT_REFUSED',
  'ACCOUNT_SIGN_IN_REQUIRED',
  'ACCOUNT_TOKEN_INVALID',
  'INVALID_CONFIG',
  'UNSUPPORTED_CONTENT',
  'UNSUPPORTED_OPTION',
  'settings/default-save-failed',
  'RESPONSE_TOO_LARGE',
  'CARRIER_LOST',
  'CARRIER_REFUSED',
  'PROTOCOL',
  'CLOSED',
  'HTTP',
};
const _publicModels = {
  'deepseek-v4-pro',
  'deepseek-v4-flash',
  'deepseek-v4.1-flash',
  'deepseek-v4.1-pro',
  'deepseek-flash',
  'deepseek-chat',
  'deepseek-reasoner',
};
const _outcomes = {
  'hostRetry': {'scheduled', 'started'},
  'turn': {'failed', 'completed', 'stopped'},
  'prompt': {'failed', 'unknown'},
  'attachment': {'failed'},
  'selection': {'confirmed', 'failed', 'unknown', 'defaultNotSaved'},
  'manualRetry': {'accepted', 'failed', 'unknown'},
};

String _safeCode(Object? code) {
  if (code is! String || code.length > 48) return 'UNKNOWN';
  if (_codes.contains(code)) return code;
  if (RegExp(r'^HTTP_[45][0-9]{2}$').hasMatch(code)) return code;
  return 'UNKNOWN';
}

/// Rebuild the shape again at export; current builds may read older records.
List<Map<String, Object?>> diagnosticModelEvents(Object? raw) {
  if (raw is! List) return const [];
  final records = <Map<String, Object?>>[];
  for (final row in raw.skip(max(0, raw.length - ModelEventLog.limit))) {
    if (row is! Map) continue;
    final at = row['at'];
    final stage = row['stage'];
    final outcome = row['outcome'];
    if (at is! int || at < 0 || at > 253402300799999 || _outcomes[stage]?.contains(outcome) != true) continue;
    records.add({
      'at': at,
      'stage': stage,
      'outcome': outcome,
      if (row['code'] != null) 'code': _safeCode(row['code']),
      if (row['status'] case final int value when value >= 100 && value <= 599) 'status': value,
      if (row['group'] case final int value when value >= 0 && value < 1 << 30) 'group': value,
      if (row['retry'] case final int value when value > 0 && value <= 100000) 'retry': value,
      if (row['maxRetries'] case final int value when value >= 0 && value <= 100000) 'maxRetries': value,
      if (row['delayMs'] case final int value when value >= 0 && value <= 86400000) 'delayMs': value,
      if (row['selection'] case final String model) 'selection': _publicModels.contains(model) ? model : 'other',
    });
  }
  return records;
}

/// Persist asynchronously; retain a bounded local copy when storage is absent
/// or a write failed. Collection must never block delivery or retry a prompt.
class ModelEventLog {
  ModelEventLog(this._persist);
  static const limit = 40;
  final Future<void> Function(Map<String, Object?>) _persist;
  final Queue<Map<String, Object?>> _recent = Queue();
  final Set<Future<void>> _pending = {};

  List<Map<String, Object?>> snapshot() => List.unmodifiable(_recent);
  Future<void> flush() async {
    await Future.wait(_pending.toList());
  }

  void record(Map<String, Object?> fields) {
    final safe = diagnosticModelEvents([
      {'at': DateTime.now().millisecondsSinceEpoch, ...fields},
    ]);
    if (safe.isEmpty) return;
    if (_recent.length == limit) _recent.removeFirst();
    _recent.add(safe.single);
    if (_pending.length >= limit) return;
    final write = Future.sync(() => _persist(safe.single)).catchError((Object _) {});
    _pending.add(write);
    unawaited(write.whenComplete(() => _pending.remove(write)));
  }
}

/// One observer per session follow. It never submits prompts or switches
/// providers. Group numbers correlate a single turn without identifying a chat.
class ModelTurnEvents {
  ModelTurnEvents(this._record);
  final void Function(Map<String, Object?>) _record;
  static final _random = Random();
  int? _retryTurn;
  int? _group;

  void _clear() {
    _retryTurn = null;
    _group = null;
  }

  void observe(DshEvent event, {required int cursor, ModelSelection? selection}) {
    if (event is SessionSnapshotEvent) {
      if (!event.isResync) {
        _clear();
        return; // Opening history is not a fresh failure.
      }
      for (final item in event.events) {
        if (item.seq > cursor) _observe(item, null);
      }
    } else if (event is SessionLogEvent && event.seq > cursor) {
      _observe(event, selection);
    }
  }

  int _groupFor(int turn) {
    if (_retryTurn != turn) _clear();
    _retryTurn = turn;
    return _group ??= _random.nextInt(1 << 30);
  }

  void _observe(SessionLogEvent event, ModelSelection? selection) {
    switch (event) {
      case TurnStartedEvent():
        _clear();
      case LlmRetryEvent():
        _record({
          'group': _groupFor(event.turn),
          'stage': 'hostRetry',
          'outcome': 'scheduled',
          'retry': event.retry,
          'maxRetries': ?event.maxRetries,
          'delayMs': event.delayMs,
          'code': _safeCode(event.failure?.code),
          'status': ?event.failure?.status,
          'selection': ?_selection(selection),
        });
      case UnknownEvent(type: 'llm/retry-started', data: {'turn': final int turn, 'retry': final int retry}):
        _record({'group': _groupFor(turn), 'stage': 'hostRetry', 'outcome': 'started', 'retry': retry});
      case TurnEndedEvent(:final reason):
        final afterRetry = event.turn == _retryTurn;
        if (reason.isError || afterRetry) {
          _record({
            if (afterRetry) 'group': _group,
            'stage': 'turn',
            'outcome': reason.isError ? 'failed' : (reason.isCompleted ? 'completed' : 'stopped'),
            if (reason.isError) 'code': _safeCode(reason.error?.code),
            'status': ?reason.error?.status,
            'selection': ?_selection(selection),
          });
        }
        _clear();
      default:
        break;
    }
  }

  String? _selection(ModelSelection? selection) => selection == null
      ? null
      : selection.provider == 'deepseek' && _publicModels.contains(selection.model)
      ? selection.model
      : 'other';

  void selected(ModelSelectionResult result) {
    final failed = result.defaultSave?.status == ModelDefaultSaveStatus.failed;
    _record({
      'stage': 'selection',
      'outcome': failed ? 'defaultNotSaved' : 'confirmed',
      'selection': ?_selection(result.selected),
      if (failed) 'code': _safeCode(result.defaultSave?.code),
    });
  }

  void continued() => _record({'stage': 'manualRetry', 'outcome': 'accepted'});

  void failure(String stage, Object error, {bool? unknown}) {
    final code = switch (error) {
      DshRemoteException(:final code, :final details) =>
        details['reason'] == 'MODEL_DOES_NOT_SUPPORT_IMAGES' ? 'MODEL_DOES_NOT_SUPPORT_IMAGES' : _safeCode(code),
      DshTransportException() => 'TRANSPORT',
      DshCarrierLostException() => 'CARRIER_LOST',
      DshCarrierRefusedException() => 'CARRIER_REFUSED',
      DshProtocolException() => 'PROTOCOL',
      DshClosedException() => 'CLOSED',
      DshHttpException() => 'HTTP',
      TimeoutException() => 'TIMEOUT',
      _ => 'UNKNOWN',
    };
    final uncertain =
        unknown ?? (error is DshTransportException || error is DshCarrierLostException || error is TimeoutException);
    _record({
      'stage': stage,
      'outcome': uncertain ? 'unknown' : 'failed',
      'code': code,
      if (error is DshHttpException) 'status': error.statusCode,
    });
  }
}
