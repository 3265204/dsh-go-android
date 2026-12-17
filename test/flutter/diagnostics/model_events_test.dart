import 'dart:async';
import 'dart:convert';

import 'package:dsh_app/diagnostics/diagnostics_channel.dart';
import 'package:dsh_app/diagnostics/model_events.dart';
import 'package:dsh_app/state/chat/chat_state.dart';
import 'package:dsh_app/state/engine/connection_state.dart';
import 'package:dsh_app/state/session/session_detail_state.dart';
import 'package:dsh_app/ui/chat/widgets/notice_row.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _private = 'PRIVATE_MODEL_OR_REQUEST_KEY';

SessionLogEvent _event(int seq, String type, Map<String, Object?> fields) => SessionLogEvent.fromJson({
  'seq': seq,
  'type': type,
  'time': 123,
  'data': {'turn': 1, 'step': 1, ...fields},
});

final _scheduled = _event(1, 'llm/retry', {
  'retryId': _private,
  'provider': _private,
  'policyKey': _private,
  'retry': 1,
  'maxRetries': 2,
  'delayMs': 500,
  'failure': {'code': 'RATE_LIMIT', 'message': _private, 'status': 429, 'body': _private},
});
final _started = _event(2, 'llm/retry-started', {'retryId': _private, 'retry': 1});
final _ended = _event(3, 'turn/end', {
  'reason': {'kind': 'completed'},
});
final _failure = _event(4, 'turn/end', {
  'reason': {
    'kind': 'error',
    'error': {'code': 'TIMEOUT', 'message': _private},
  },
});

class _Client extends DshClient {
  _Client() : super(DshConnection(Uri.parse('http://127.0.0.1')));
  final changes = <Completer<ModelSelectionResult>>[];
  final events = StreamController<DshEvent>.broadcast(sync: true);

  @override
  Stream<DshEvent> watch(String sessionId, {WatchOptions options = const WatchOptions()}) => events.stream;

  @override
  Future<ModelSelectionResult> setModelResult(
    String sessionId, {
    required String provider,
    required String model,
    String? reasoningEffort,
  }) {
    final change = Completer<ModelSelectionResult>();
    changes.add(change);
    return change.future;
  }
}

class _Panels extends SessionPanelsController {
  _Panels() : super('private-chat');
  @override
  SessionPanels build() => SessionPanels.empty;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('records scheduled, started and turn outcome separately without provider data', () async {
    final saved = <Map<String, Object?>>[];
    final log = ModelEventLog((row) async => saved.add(row));
    final observer = ModelTurnEvents(log.record);
    for (final event in [_scheduled, _started, _ended, _failure]) {
      observer.observe(
        event,
        cursor: event.seq - 1,
        selection: const ModelSelection(provider: _private, model: _private),
      );
    }
    observer.observe(_failure, cursor: 4);
    await log.flush();
    expect(saved.map((e) => e['outcome']), ['scheduled', 'started', 'completed', 'failed']);
    expect(saved.first, containsPair('code', 'RATE_LIMIT'));
    expect(saved.first['status'], 429);
    expect(saved.first['maxRetries'], 2);
    expect(saved.first['delayMs'], 500);
    expect(saved.first['selection'], 'other');
    expect(saved.take(3).map((e) => e['group']).toSet(), {saved.first['group']});
    expect(saved.last['group'], isNull);
    expect(saved.last['code'], 'TIMEOUT');
    expect(jsonEncode(saved), isNot(contains(_private)));
  });

  test('history is not a new incident; resync records only the gap, not a fake retry start', () {
    final observed = <Map<String, Object?>>[];
    final observer = ModelTurnEvents(observed.add);
    SessionSnapshotEvent snapshot(bool resync) => SessionSnapshotEvent.fromJson('private-chat', {
      'cursor': 5,
    }, isResync: resync).withEvents([_scheduled, _started, _ended, _failure]);
    observer.observe(snapshot(false), cursor: -1);
    expect(observed, isEmpty);
    observer.observe(snapshot(true), cursor: 3);
    expect(observed.single['outcome'], 'failed');
    observer.observe(_scheduled, cursor: 0);
    observer.observe(
      _event(2, 'turn/end', {
        'reason': {'kind': 'aborted'},
      }),
      cursor: 1,
    );
    expect(observed.map((e) => e['outcome']), ['failed', 'scheduled', 'stopped']);
  });

  test('disk and process data are bounded and re-allowlisted at read', () async {
    final log = ModelEventLog((_) async => throw StateError(_private));
    final observer = ModelTurnEvents(log.record);
    for (var i = 0; i < 55; i++) {
      observer.failure('prompt', const DshRemoteException(_private, _private, {'token': _private}));
    }
    observer.failure('prompt', const DshCarrierLostException(_private));
    await log.flush();
    expect(log.snapshot(), hasLength(40));
    expect(log.snapshot().last, containsPair('outcome', 'unknown'));
    expect(log.snapshot().first['code'], 'UNKNOWN');
    final old = diagnosticsFromRows([
      ...log.snapshot(),
      {'stage': _private, 'outcome': 'failed', 'at': 3},
      {
        'at': 2,
        'stage': 'turn',
        'outcome': 'failed',
        'selection': _private,
        'code': _private,
        'retry': -1,
        'delayMs': 999999999999,
        'status': 900,
        'group': 4294967295,
        'message': _private,
      },
    ]);
    expect(old.length, lessThanOrEqualTo(40));
    expect(old.last, {'at': 2, 'stage': 'turn', 'outcome': 'failed', 'selection': 'other', 'code': 'UNKNOWN'});
    expect(jsonEncode(old), isNot(contains(_private)));
  });

  test('a rejected choice cannot restore an earlier unconfirmed model', () async {
    const channel = MethodChannel('dsh/diagnostics');
    final writes = <MethodCall>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      writes.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final client = _Client();
    addTearDown(client.close);
    addTearDown(client.events.close);
    final container = ProviderContainer(
      overrides: [
        activeConnectionProvider.overrideWithValue(AsyncData(HostConnection(client: client, isLocal: true))),
        sessionPanelsProvider('private-chat').overrideWith(_Panels.new),
      ],
    );
    addTearDown(container.dispose);
    final provider = chatProvider('private-chat');
    final watch = container.listen(provider, (_, _) {});
    addTearDown(watch.close);
    final chat = container.read(provider.notifier);
    const a = ModelSelection(provider: 'deepseek', model: 'deepseek-flash');
    final confirmed = chat.setModel(a);
    client.changes[0].complete(const ModelSelectionResult(selected: a));
    expect(await confirmed, isTrue);
    final b = chat.setModel(const ModelSelection(provider: _private, model: 'b'));
    final c = chat.setModel(const ModelSelection(provider: _private, model: 'c'));
    expect(container.read(provider).model, same(a));
    client.changes[2].completeError(const DshRemoteException('session/model-unavailable', _private));
    expect(await c, isFalse);
    client.changes[1].completeError(const DshTransportException(_private));
    expect(await b, isFalse);
    expect(container.read(provider).model, same(a));
    await modelEventLog.flush();
    expect(writes.map((e) => e.method), ['recordModelEvent', 'recordModelEvent']);
    expect((writes.last.arguments as Map)['code'], 'session/model-unavailable');
    // Unlike the superseded RPC result, a durable model/selection is the
    // host's actual choice. A later rejection must roll back to that choice.
    const accepted = ModelSelection(provider: 'deepseek', model: 'deepseek-v4-pro');
    final pendingB = chat.setModel(accepted);
    final pendingC = chat.setModel(const ModelSelection(provider: _private, model: 'c'));
    client.events.add(ModelSelectedEvent(1, DateTime.utc(2026), const {}, selection: accepted));
    client.changes[3].complete(const ModelSelectionResult(selected: accepted));
    expect(await pendingB, isFalse);
    client.changes[4].completeError(const DshRemoteException('session/model-unavailable', _private));
    expect(await pendingC, isFalse);
    expect(container.read(provider).model, same(accepted));
    client.events.add(_failure);
    await modelEventLog.flush();
    expect((writes.last.arguments as Map)['code'], 'TIMEOUT');
    expect((writes.last.arguments as Map)['selection'], 'deepseek-v4-pro');
    expect(jsonEncode(writes.map((call) => call.arguments).toList()), isNot(contains(_private)));
  });

  testWidgets('changing a model is separate from retry and never resends on tap', (tester) async {
    var changes = 0;
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        home: Scaffold(
          body: NoticeRow(
            item: const NoticeChatItem(
              seq: 1,
              kind: 'error',
              text: '',
              failure: LlmFailure(code: 'TIMEOUT', message: ''),
            ),
            action: (
              label: '重试',
              onPressed: () {
                retries++;
              },
            ),
            onSwitchModel: () {
              changes++;
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('模型响应超时'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('换模型'));
    await tester.pump();
    expect(changes, 1);
    expect(retries, 0);
    expect(tester.takeException(), isNull);
  });
}

List<Map<String, Object?>> diagnosticsFromRows(List<Object?> rows) =>
    diagnosticEvidenceFacts({'modelEvents': rows})['modelEvents'] as List<Map<String, Object?>>;
