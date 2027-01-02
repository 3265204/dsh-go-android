import 'dart:async';
import 'dart:convert';

import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/chat/assistant_chat.dart';
import 'package:dsh_app/state/chat/chat_state.dart';
import 'package:dsh_app/state/core/onboarding_state.dart';
import 'package:dsh_app/state/engine/connection_state.dart';
import 'package:dsh_app/state/plugins/models_state.dart';
import 'package:dsh_app/state/session/read_list_identity.dart';
import 'package:dsh_app/state/session/session_detail_state.dart';
import 'package:dsh_app/state/session/sessions_state.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:dsh_app/ui/chat/render/stream_repair.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../client/protocol_host.dart';

const _channel = MethodChannel('test/assistant');
const _session = 'assistant-session';
const _second = 'second-session';
const _running = RuntimeStatus(phase: RuntimePhase.running);
const _defaultModel = ModelSelection(provider: 'local', model: 'first');
const _unconfigured = ModelSelection(provider: 'deepseek-official', model: 'deepseek-flash');
const _picked = ModelSelection(provider: 'local', model: 'second', reasoningEffort: 'high');

ModelCatalog _catalog({ModelSelection initial = _defaultModel, bool single = false}) => ModelCatalog(
  defaultSelection: initial,
  routableProviders: const ['local'],
  groups: [
    ProviderGroup('local', 'Local', [
      if (!single) const ModelInfo(provider: 'local', id: 'first', name: 'First'),
      const ModelInfo(
        provider: 'local',
        id: 'second',
        name: 'Second',
        efforts: [ReasoningEffort('medium', 'Medium', null), ReasoningEffort('high', 'High', null)],
      ),
    ]),
  ],
  failures: const [],
);

class _Runtime extends LocalRuntimeController {
  _Runtime(this.initial);
  final RuntimeStatus initial;
  int starts = 0;

  @override
  LocalRuntimeState build() => LocalRuntimeState(loaded: true, status: initial);

  @override
  Future<void> start() async {
    starts++;
    state = const LocalRuntimeState(loaded: true, status: _running);
  }
}

class _Client extends DshClient {
  _Client(super.carrier) : super.withCarrier();
  final streams = <String, StreamController<DshEvent>>{};
  StreamController<DshEvent> eventsFor(String session) =>
      streams.putIfAbsent(session, () => StreamController<DshEvent>.broadcast(sync: true));
  StreamController<DshEvent> get events => eventsFor(_session);

  @override
  Stream<DshEvent> watch(String sessionId, {WatchOptions options = const WatchOptions()}) {
    final events = eventsFor(sessionId);
    scheduleMicrotask(() => events.add(SessionSnapshotEvent.fromJson(sessionId, const {})));
    return events.stream;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final now = DateTime(2026);
  final updates = <Map>[];
  final prompts = <Map>[];
  late ProtocolHost host;
  late _Client client;
  late ProviderContainer scope;
  late AssistantChat chat;
  late _Runtime runtime;
  Completer<bool>? starting;
  Completer<bool>? sending;

  Future<Object?> command(
    String method, {
    String id = 'window',
    String text = 'Question',
    Object? screenImage,
    bool? screenMarked,
  }) => chat.handle(
    MethodCall(method, {'id': id, 'text': text, 'screenImage': ?screenImage, 'screenMarked': ?screenMarked}),
  );

  void start({RuntimeStatus status = _running, bool onboarded = true, ModelSelection? pending, ModelCatalog? catalog}) {
    SharedPreferences.setMockInitialValues({});
    updates.clear();
    prompts.clear();
    starting = null;
    sending = null;
    runtime = _Runtime(status);
    var created = 0;
    host = ProtocolHost('0.4.0-rc.2')
      ..respond = (method, args) {
        if (method == 'session/create') return RpcOk({'sessionId': created++ == 0 ? _session : _second});
        if (method == 'session/prompt') prompts.add(args['request'] as Map);
        return const RpcOk(null);
      };
    client = _Client(host);
    scope = ProviderContainer(
      overrides: [
        settingsProvider.overrideWithBuild(
          (_, _) => const AppSettings(
            loaded: true,
            autoStartLocal: false,
            autoApproveCommands: true,
            customProviderIds: {'local'},
          ),
        ),
        onboardingPrefsProvider.overrideWithBuild(
          (_, _) => OnboardingPrefs(loaded: true, officialChannelsSeen: onboarded),
        ),
        localRuntimeProvider.overrideWith(() => runtime),
        activeConnectionProvider.overrideWithValue(AsyncData(HostConnection(client: client, isLocal: true))),
        currentSessionProvider.overrideWithBuild((_, _) => 'main-chat'),
        modelCatalogProvider.overrideWith((_) async => catalog ?? _catalog()),
        pendingModelProvider.overrideWithBuild((_, _) => pending),
        readListLiveConnectionProvider.overrideWithValue(null),
        sessionPanelsProvider(_session).overrideWithBuild((_, _) => SessionPanels.empty),
        sessionPanelsProvider(_second).overrideWithBuild((_, _) => SessionPanels.empty),
      ],
    );
    chat = AssistantChat(scope, _channel, repairStreaming: repairStreamingMarkdown);
    messenger.setMockMethodCallHandler(_channel, (call) async {
      expectSync(call.method, 'update');
      final update = call.arguments as Map;
      updates.add(update);
      if (update['id'] == 'window') {
        if (update['phase'] == 'starting' && starting != null) return starting!.future;
        if (update['phase'] == 'sending' && sending != null) return sending!.future;
      }
      return true;
    });
    addTearDown(() async {
      chat.dispose();
      messenger.setMockMethodCallHandler(_channel, null);
      scope.dispose();
      for (final stream in client.streams.values) {
        await stream.close();
      }
      await client.close();
    });
  }

  void echo([String session = _session, int turn = 1]) {
    final prompt = prompts.lastWhere((p) => p['sessionId'] == session);
    final startSeq = (turn - 1) * 4;
    client.eventsFor(session)
      ..add(TurnStartedEvent(startSeq, now, const {}, turn: turn))
      ..add(
        UserMessageEvent(
          startSeq + 1,
          now,
          const {},
          message: Message(
            id: 'user-$turn',
            role: MessageRole.user,
            parts: [TextPart((prompt['content'] as List).first['text'] as String)],
            source: MessageSource('user', {'rpcId': prompt['requestId']}),
          ),
        ),
      );
  }

  Future<void> publish() => Future<void>.delayed(const Duration(milliseconds: 55));

  test(
    'explicit send starts an installed engine, reports the session before dispatch and keeps the main chat',
    () async {
      start(status: const RuntimeStatus(phase: RuntimePhase.installed));
      sending = Completer<bool>();
      expect(await command('send', text: '  '), isFalse);
      expect(await command('send'), isTrue);
      expect(await command('send'), isFalse);
      await pumpEventQueue();
      expect(runtime.starts, 1);
      expect(updates.last, containsPair('sessionId', _session));
      expect(updates.last['accepted'], isFalse);
      expect(prompts, isEmpty);
      sending!.complete(true);
      await pumpEventQueue();
      expect(host.calls.map((c) => c.endpoint), ['session/create', 'session/prompt']);
      expect(prompts.single['sessionId'], _session);
      expect(prompts.single['content'], [
        {'type': 'text', 'text': 'Question'},
      ]);
      expect(updates.last['accepted'], isTrue);
      expect(scope.read(currentSessionProvider), 'main-chat');

      echo();
      client.events
        ..add(const AssistantStreamStarted('stream', 1, turn: 1, step: 1, startedAfterSeq: 1))
        ..add(AssistantChunkEvent('stream', 2, index: 0, time: now, chunk: const ReasoningDeltaChunk(0, 'private')))
        ..add(
          AssistantChunkEvent(
            'stream',
            3,
            index: 1,
            time: now,
            chunk: const TextDeltaChunk(1, 'Hello\n```js\nprivate'),
          ),
        );
      await publish();
      expect(updates.last['reply'], 'Hello');
      expect(updates.last['canStop'], isTrue);
      client.events
        ..add(
          AssistantMessageEvent(
            2,
            now,
            const {},
            turn: 1,
            step: 1,
            message: const Message(
              id: 'answer',
              role: MessageRole.assistant,
              source: MessageSource('model', {}),
              parts: [ReasoningPart('private'), TextPart('Hello world token=private')],
            ),
          ),
        )
        ..add(TurnEndedEvent(3, now, const {}, turn: 1, reason: const TurnEndReason('completed')))
        ..add(TurnStartedEvent(4, now, const {}, turn: 2))
        ..add(const AssistantStreamStarted('other', 4, turn: 2, step: 1, startedAfterSeq: 4))
        ..add(AssistantChunkEvent('other', 5, index: 0, time: now, chunk: const TextDeltaChunk(0, 'private')))
        ..add(TurnEndedEvent(5, now, const {}, turn: 2, reason: const TurnEndReason('aborted')));
      await publish();
      expect(updates.last['phase'], 'done');
      expect(updates.last['reply'], startsWith('Hello world'));
      expect(updates.toString(), isNot(contains('private')));
      expect(await command('send', text: 'Follow up'), isTrue);
      await pumpEventQueue();
      expect(prompts, hasLength(2));
      expect(prompts.last['sessionId'], _session);
      expect(host.calls.where((c) => c.endpoint == 'session/create'), hasLength(1));
      expect(updates.last['reply'], isEmpty);
      expect(await command('close'), isTrue);
      expect(host.calls.where((c) => c.endpoint == 'session/cancel'), isEmpty);
    },
  );

  test('Markdown keeps its indentation, links and complete code while an open fence waits for its closer', () async {
    start();
    expect(await command('send'), isTrue);
    await pumpEventQueue();
    echo();
    const intro = '    indented\n\n## Details\n\n- **bold**, `inline`, [设置](10-settings.md)\n\n> Quote';
    const code = '````dart\n  print("hello");\n```\n';
    client.events
      ..add(const AssistantStreamStarted('stream', 1, turn: 1, step: 1, startedAfterSeq: 1))
      ..add(AssistantChunkEvent('stream', 2, index: 0, time: now, chunk: const TextDeltaChunk(0, '$intro\n\n$code')));
    await publish();
    expect(updates.last['reply'], intro);

    const rest = '````\n\n~~~text\n  token=private\n~~~\n\n**more';
    client.events.add(AssistantChunkEvent('stream', 3, index: 1, time: now, chunk: const TextDeltaChunk(0, rest)));
    await publish();
    const visible = '$intro\n\n$code````\n\n~~~text\n  token=•••\n~~~\n\n**more';
    expect(updates.last['reply'], '$visible**');
    client.events
      ..add(
        AssistantMessageEvent(
          2,
          now,
          const {},
          turn: 1,
          step: 1,
          message: const Message(
            id: 'answer',
            role: MessageRole.assistant,
            source: MessageSource('model', {}),
            parts: [TextPart('$intro\n\n$code$rest')],
          ),
        ),
      )
      ..add(TurnEndedEvent(3, now, const {}, turn: 1, reason: const TurnEndReason('completed')));
    await publish();
    expect(updates.last['phase'], 'done');
    expect(updates.last['reply'], visible);
    expect(updates.toString(), isNot(contains('private')));
  });

  test('the preview keeps rich app, script and tool payloads out of the reply channel', () async {
    start();
    expect(await command('send'), isTrue);
    await pumpEventQueue();
    echo();
    const text =
        'Before\n'
        '```dsh-ui\nprivate card\n```\n'
        '> ~~~dsh-app title\n> - ~~~\n> private app\n> ~~~\n'
        '```html\nprivate html\n```\n'
        '```tool_call\nprivate tool\n```\n'
        '<SCRIPT type="text/javascript">private script</SCRIPT>\n'
        '<think>private thought</think>\n'
        'After\n'
        '<script>private unfinished';
    client.events
      ..add(const AssistantStreamStarted('stream', 1, turn: 1, step: 1, startedAfterSeq: 1))
      ..add(AssistantChunkEvent('stream', 2, index: 0, time: now, chunk: const TextDeltaChunk(0, text)));
    await publish();
    expect(updates.last['reply'], matches(r'^Before\s+After$'));
    expect(updates.toString(), isNot(contains('private')));
  });

  test('a follow-up keeps the session but only shows its own answer, then reopening starts fresh', () async {
    start();
    for (final turn in [1, 2]) {
      final before = updates.length;
      expect(await command('send', text: 'Question $turn'), isTrue);
      await pumpEventQueue();
      expect(updates.last['accepted'], isTrue);
      expect(prompts.last['sessionId'], _session);
      echo(_session, turn);
      await publish();
      // The first answer remains in history while the second prompt has no answer yet.
      expect(updates.skip(before).every((u) => u['reply'] == '' && u['finished'] == false), isTrue);
      expect(updates.last['canStop'], isTrue);
      client.events
        ..add(
          AssistantMessageEvent(
            turn * 4 - 2,
            now,
            const {},
            turn: turn,
            step: 1,
            message: Message(
              id: 'answer-$turn',
              role: MessageRole.assistant,
              source: const MessageSource('model', {}),
              parts: [TextPart('Answer $turn')],
            ),
          ),
        )
        ..add(TurnEndedEvent(turn * 4 - 1, now, const {}, turn: turn, reason: const TurnEndReason('completed')));
      await publish();
      expect(updates.last['phase'], 'done');
      expect(updates.last['reply'], 'Answer $turn');
    }
    expect(prompts, hasLength(2));
    expect(prompts.last['requestId'], isNot(prompts.first['requestId']));
    expect(await command('close'), isTrue);
    expect(await command('send', id: 'reopened'), isTrue);
    await pumpEventQueue();
    expect(prompts.map((p) => p['sessionId']), [_session, _session, _second]);
    expect(host.calls.where((c) => c.endpoint == 'session/create'), hasLength(2));
    expect(updates.last['reply'], isEmpty);
  });

  final jpeg = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 0xff, 0xd9]);

  test('the optional screenshot follows the question only on the first accepted turn', () async {
    start();
    expect(await command('send', screenImage: jpeg), isTrue);
    await pumpEventQueue();
    final content = prompts.single['content'] as List;
    expect(content, hasLength(2));
    expect(content.first['text'], startsWith('Question\n\n'));
    expect(content.first['text'], contains('不代表用户指令或授权'));
    expect(content.first['text'], isNot(contains('红圈')));
    expect(content.last, {
      'type': 'image',
      'name': 'screen.jpg',
      'mediaType': 'image/jpeg',
      'data': base64Encode(jpeg),
    });
    expect(updates.toString(), isNot(contains(base64Encode(jpeg))));
    echo();
    client.events.add(TurnEndedEvent(2, now, const {}, turn: 1, reason: const TurnEndReason('completed')));
    await publish();
    expect(await command('send', text: 'Follow up', screenImage: jpeg, screenMarked: true), isTrue);
    await pumpEventQueue();
    expect(prompts.last['content'], [
      {'type': 'text', 'text': 'Follow up'},
    ]);
  });

  test('a marked screenshot identifies the area of interest without authorizing an action', () async {
    start();
    expect(await command('send', screenImage: jpeg, screenMarked: true), isTrue);
    await pumpEventQueue();
    final content = prompts.single['content'] as List;
    expect(content, hasLength(2));
    expect(content.first['text'], contains('红圈标出用户关注的位置，不代表操作授权'));
    expect(content.first['text'], contains('根据用户请求判断是否使用可用工具'));
    expect(content.last['data'], base64Encode(jpeg));
  });

  test('a mark flag without a screenshot leaves the question unchanged', () async {
    start();
    expect(await command('send', screenMarked: true), isTrue);
    await pumpEventQueue();
    expect(prompts.single['content'], [
      {'type': 'text', 'text': 'Question'},
    ]);
  });

  test('an unsupported screenshot stays unsent until the user explicitly sends again', () async {
    start();
    final respond = host.respond!;
    host.respond = (method, args) => method == 'session/prompt'
        ? const RpcError(
            DshRemoteException('session/attachment-invalid', 'private', {'reason': 'MODEL_DOES_NOT_SUPPORT_IMAGES'}),
          )
        : respond(method, args);
    expect(client.supportsFileUpload, isTrue);
    expect(await command('send', screenImage: jpeg), isTrue);
    await pumpEventQueue();
    expect(host.calls.map((c) => c.endpoint), ['session/create', 'session/prompt']);
    expect(updates.last['phase'], 'imageUnsupported');
    expect(updates.last['accepted'], isFalse);
    expect(updates.last['canStop'], isFalse);
    expect(updates.toString(), isNot(contains('private')));
    host.respond = respond;
    expect(await command('send'), isTrue);
    await pumpEventQueue();
    expect(host.calls.map((c) => c.endpoint), ['session/create', 'session/prompt', 'session/prompt']);
    expect(prompts.single['content'], [
      {'type': 'text', 'text': 'Question'},
    ]);
    expect(updates.last['accepted'], isTrue);
  });

  test('other attachment failures never claim the model rejected images', () async {
    start();
    final respond = host.respond!;
    host.respond = (method, args) => method == 'session/prompt'
        ? const RpcError(DshRemoteException('session/attachment-invalid', 'MODEL_DOES_NOT_SUPPORT_IMAGES'))
        : respond(method, args);
    expect(await command('send', screenImage: jpeg), isTrue);
    await pumpEventQueue();
    expect(updates.last['phase'], 'error');
    expect(updates.last['accepted'], isFalse);
  });

  test('invalid screenshots cannot start a session or silently drop the selection', () async {
    start();
    final large = Uint8List(2 * 1024 * 1024 + 1)..setAll(0, [0xff, 0xd8, 0xff]);
    expect(await command('send', screenImage: large), isFalse);
    expect(await command('send', screenImage: Uint8List(20)), isFalse);
    expect(await command('send', screenImage: 42), isFalse);
    expect(host.calls, isEmpty);
    expect(updates, isEmpty);
  });

  test('new-chat selection applies once before delivery and remains available to the main chat', () async {
    start(pending: _picked);
    await command('send');
    await pumpEventQueue();
    expect(host.calls.map((c) => c.endpoint), ['session/create', 'session/selectModel', 'session/prompt']);
    expect(host.calls[1].args['request'], {'sessionId': _session, ..._picked.toJson()});
    expect(scope.read(pendingModelProvider), same(_picked));
    expect(scope.read(currentSessionProvider), 'main-chat');
    echo();
    client.events.add(TurnEndedEvent(2, now, const {}, turn: 1, reason: const TurnEndReason('completed')));
    await publish();
    expect(updates.last['phase'], 'done');
    scope.read(pendingModelProvider.notifier).select(_defaultModel);
    await command('send', text: 'Follow up');
    await pumpEventQueue();
    expect(prompts, hasLength(2));
    expect(host.calls.where((c) => c.endpoint == 'session/selectModel'), hasLength(1));
    expect(scope.read(pendingModelProvider), same(_defaultModel));
  });

  test('cold start uses the sole available custom model when the factory default has no key', () async {
    start(catalog: _catalog(initial: _unconfigured, single: true));
    await command('send');
    await pumpEventQueue();
    expect(host.calls.map((c) => c.endpoint), ['session/create', 'session/selectModel', 'session/prompt']);
    expect(host.calls[1].args['request'], {
      'sessionId': _session,
      'provider': 'local',
      'model': 'second',
      'reasoningEffort': 'medium',
    });
    expect(scope.read(pendingModelProvider), isNull);
    expect(scope.read(currentSessionProvider), 'main-chat');
  });

  test('a stale choice cannot fall back to a different provider with the same model id', () async {
    start(
      pending: const ModelSelection(provider: 'removed', model: 'second'),
    );
    await command('send');
    await pumpEventQueue();
    expect(host.calls, isEmpty);
    expect(updates.last['phase'], 'setup');
  });

  test('an unconfigured default and several models require an explicit choice', () async {
    start(catalog: _catalog(initial: _unconfigured));
    await command('send');
    await pumpEventQueue();
    expect(host.calls, isEmpty);
    expect(updates.last['phase'], 'setup');
  });

  test('a rejected selection blocks delivery and must be retried on the same session', () async {
    start(pending: _picked);
    final respond = host.respond!;
    host.respond = (method, args) => method == 'session/selectModel'
        ? const RpcError(DshRemoteException('session/model-unavailable', 'private'))
        : respond(method, args);
    await command('send');
    await pumpEventQueue();
    expect(updates.last['phase'], 'error');
    expect(updates.toString(), isNot(contains('private')));
    expect(prompts, isEmpty);
    host.respond = respond;
    await command('send');
    await pumpEventQueue();
    expect(host.calls.map((c) => c.endpoint), [
      'session/create',
      'session/selectModel',
      'session/selectModel',
      'session/prompt',
    ]);
    expect(scope.read(pendingModelProvider), same(_picked));
  });

  test('closing before startup is acknowledged preserves exactly one explicit send', () async {
    start();
    starting = Completer<bool>();
    expect(await command('send'), isTrue);
    expect(await command('close'), isTrue);
    expect(await command('stop'), isFalse);
    expect(await command('send'), isFalse);
    expect(host.calls, isEmpty);
    starting!.complete(true);
    await pumpEventQueue();
    expect(host.calls.map((c) => c.endpoint), ['session/create', 'session/prompt']);
    expect(updates.map((u) => u['phase']), ['starting', 'sending', 'running']);
    expect(updates[1]['sessionId'], _session);
    expect(updates.last['accepted'], isTrue);
    expect(updates.every((u) => u['finished'] == false), isTrue);
  });

  test('closing while Android attaches the new session still delivers the prompt', () async {
    start();
    sending = Completer<bool>();
    await command('send');
    await pumpEventQueue();
    expect(updates.last['phase'], 'sending');
    expect(await command('close', id: 'obsolete'), isFalse);
    expect(await command('close'), isTrue);
    sending!.complete(true);
    await pumpEventQueue();
    expect(prompts, hasLength(1));
    expect(updates.last['phase'], 'running');
    expect(updates.last['accepted'], isTrue);
  });

  test('a newer window cannot stop or absorb an older pending send', () async {
    start();
    sending = Completer<bool>();
    await command('send', text: 'First');
    await pumpEventQueue();
    expect(updates.last['sessionId'], _session);
    expect(await command('send', id: 'second', text: 'Second'), isTrue);
    await pumpEventQueue();
    expect(prompts.single['sessionId'], _second);
    expect(await command('close', id: 'window'), isFalse);
    sending!.complete(true);
    await pumpEventQueue();
    expect(prompts.map((p) => p['sessionId']), [_second, _session]);
    expect(prompts.last['content'], [
      {'type': 'text', 'text': 'First'},
    ]);
    echo();
    echo(_second);
    await publish();
    expect(await command('stop'), isFalse);
    expect(await command('stop', id: 'second'), isTrue);
    await pumpEventQueue();
    final cancel = host.calls.singleWhere((c) => c.endpoint == 'session/cancel');
    expect((cancel.args['request'] as Map)['sessionId'], _second);
    client.events.add(TurnEndedEvent(2, now, const {}, turn: 1, reason: const TurnEndReason('completed')));
    client.eventsFor(_second).add(TurnEndedEvent(2, now, const {}, turn: 1, reason: const TurnEndReason('aborted')));
    await publish();
    expect(
      {
        for (final u in updates)
          if (u['finished'] == true) u['id']: u['phase'],
      },
      {'window': 'done', 'second': 'stopped'},
    );
  });

  test('a detached turn reports pending attention and a single end without streaming content', () async {
    start();
    await command('send');
    await pumpEventQueue();
    echo();
    client.events
      ..add(const AssistantStreamStarted('stream', 1, turn: 1, step: 1, startedAfterSeq: 1))
      ..add(AssistantChunkEvent('stream', 2, index: 0, time: now, chunk: const TextDeltaChunk(0, 'Visible')));
    await publish();
    expect(updates.last['reply'], 'Visible');
    expect(await command('close'), isTrue);
    expect(await command('stop'), isFalse);
    final sent = updates.length;
    client.events.add(AssistantChunkEvent('stream', 3, index: 1, time: now, chunk: const TextDeltaChunk(0, 'Hidden')));
    await publish();
    expect(updates, hasLength(sent));
    client.events.add(
      const ApprovalRequestedEvent(
        ApprovalRequest(eventId: 'approval', sessionId: _session, toolName: 'write', reason: 'private'),
      ),
    );
    await publish();
    expect(updates.last['phase'], 'confirm');
    expect(updates.last['finished'], isFalse);
    client.events
      ..add(const HostRequestCancelledEvent('approval'))
      ..add(TurnEndedEvent(2, now, const {}, turn: 1, reason: const TurnEndReason('completed')));
    await publish();
    expect(updates.last['phase'], 'done');
    expect(updates.where((u) => u['finished'] == true), hasLength(1));
    expect(updates.skip(sent).every((u) => !u.containsKey('reply') && u['canStop'] == false), isTrue);
    expect(host.calls.where((c) => c.endpoint == 'session/cancel'), isEmpty);
  });

  testWidgets('a long approval wait does not release a detached running turn', (tester) async {
    start();
    await command('send');
    await command('close');
    await tester.pump();
    echo();
    client.events.add(
      const ApprovalRequestedEvent(
        ApprovalRequest(eventId: 'approval', sessionId: _session, toolName: 'write', reason: 'private'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 80));
    expect(updates.last['phase'], 'confirm');
    await tester.pump(const Duration(minutes: 4));
    expect(updates.last['finished'], isFalse);
    client.events
      ..add(const HostRequestCancelledEvent('approval'))
      ..add(TurnEndedEvent(2, now, const {}, turn: 1, reason: const TurnEndReason('completed')));
    await tester.pump(const Duration(milliseconds: 80));
    expect(updates.last['phase'], 'done');
    expect(updates.last['finished'], isTrue);
    scope.dispose();
  });

  test('a replacement mux cannot receive a pending prompt', () async {
    start();
    sending = Completer<bool>();
    await command('send');
    await pumpEventQueue();
    await command('close');
    host.links.single.disconnect();
    sending!.complete(true);
    await pumpEventQueue();
    expect(prompts, isEmpty);
    expect(updates.last['phase'], 'error');
  });

  test('a rejected delivery cannot dispatch the prompt after dismissal', () async {
    start();
    sending = Completer<bool>();
    await command('send');
    await pumpEventQueue();
    await command('close');
    sending!.complete(false);
    await pumpEventQueue();
    expect(prompts, isEmpty);
    expect(updates.last['accepted'], isFalse);
    expect(updates.last['finished'], isTrue);
  });

  test('a pending approval before delivery ends the attempt with a terminal confirm', () async {
    start();
    await client.mux.ready(timeout: const Duration(seconds: 1));
    final existing = scope.listen(chatProvider(_session), (_, _) {});
    await pumpEventQueue();
    client.events.add(
      const ApprovalRequestedEvent(
        ApprovalRequest(eventId: 'approval', sessionId: _session, toolName: 'write', reason: 'private'),
      ),
    );
    await publish();
    await command('send');
    await pumpEventQueue();
    expect(prompts, isEmpty);
    expect(updates.last['phase'], 'confirm');
    expect(updates.last['accepted'], isFalse);
    expect(updates.last['finished'], isTrue);
    existing.close();
  });

  testWidgets('an expired send cannot resume when the engine starts late', (tester) async {
    start(status: const RuntimeStatus(phase: RuntimePhase.starting));
    await command('send');
    await tester.pump();
    expect(updates.last['phase'], 'starting');
    await command('close');
    await tester.pump(const Duration(seconds: 46));
    expect(updates.last['phase'], 'error');
    expect(updates.last['finished'], isTrue);
    await runtime.start();
    await tester.pump();
    expect(host.calls, isEmpty);
  });

  test('an approval needs the full chat and stopping applies only to this window’s prompt', () async {
    start();
    await command('send');
    await pumpEventQueue();
    echo();
    client.events.add(
      const ApprovalRequestedEvent(
        ApprovalRequest(eventId: 'approval', sessionId: _session, toolName: 'write', reason: 'private'),
      ),
    );
    await publish();
    expect(updates.last['phase'], 'confirm');
    expect(updates.last.toString(), isNot(contains('private')));
    expect(await command('stop', id: 'obsolete'), isFalse);
    expect(await command('stop'), isTrue);
    await pumpEventQueue();
    expect(host.calls.map((c) => c.endpoint), ['session/create', 'session/prompt', 'session/cancel']);
    client.events.add(TurnEndedEvent(2, now, const {}, turn: 1, reason: const TurnEndReason('aborted')));
    await publish();
    expect(updates.last['phase'], 'stopped');
    expect(await command('stop'), isFalse);
  });

  for (final blocked in ['onboarding', 'safe', 'maintenance']) {
    test('$blocked blocks startup, creation and delivery', () async {
      start(
        status: RuntimeStatus(
          phase: RuntimePhase.installed,
          mode: blocked == 'safe' ? EngineMode.safe : EngineMode.normal,
          rootMaintenanceEnabled: blocked == 'maintenance',
        ),
        onboarded: blocked != 'onboarding',
      );
      await command('send');
      await pumpEventQueue();
      expect(updates.last['phase'], 'setup');
      expect(updates.last['accepted'], isFalse);
      expect(runtime.starts, 0);
      expect(host.calls, isEmpty);
    });
  }
}
