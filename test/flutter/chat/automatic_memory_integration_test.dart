import 'dart:async';
import 'dart:convert';

import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/secrets/secure_storage.dart';
import 'package:dsh_app/state/chat/automatic_memory_dispatch.dart';
import 'package:dsh_app/state/chat/automatic_memory_route.dart';
import 'package:dsh_app/state/chat/automatic_memory_store.dart';
import 'package:dsh_app/state/chat/chat_state.dart';
import 'package:dsh_app/state/content/workspaces_state.dart';
import 'package:dsh_app/state/engine/connection_state.dart';
import 'package:dsh_app/state/plugins/models_state.dart';
import 'package:dsh_app/state/session/read_list_identity.dart';
import 'package:dsh_app/state/session/session_detail_state.dart';
import 'package:dsh_app/state/settings/ai_personalization_prefs.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Storage extends AppSecureStorage {
  String? data;
  int reads = 0;
  Future<void>? delay;
  Completer<void>? started;

  @override
  Future<String?> read({required String key}) async {
    reads++;
    started?.complete();
    await delay;
    return data;
  }

  @override
  Future<void> write({required String key, required String? value}) async => data = value;

  @override
  Future<void> delete({required String key}) async => data = null;
}

class _Prefs extends AiPersonalizationPrefsController {
  @override
  AiPersonalizationPrefs build() => prefs();

  AiPersonalizationPrefs prefs({bool enabled = true, bool sensitive = false}) => (
    loaded: true,
    homeAiSuggestionsEnabled: false,
    contextOptimizationEnabled: false,
    crossChatMemoryEnabled: enabled,
    allowSensitiveMemoryForCloud: sensitive,
  );

  void change({bool enabled = true, bool sensitive = false}) => state = prefs(enabled: enabled, sensitive: sensitive);
}

class _Wire extends DshConnection {
  _Wire() : super(Uri.parse('http://127.0.0.1'));
  final prompts = <Map<String, Object?>>[];
  Future<void> Function(String)? beforeReply;

  @override
  Future<DshHttpResponse> postJson(String path, Object? body, {Duration? timeout}) async {
    expect(path, '/api/session/prompt');
    final rpc = body as Map;
    final request = rpc['payload']['args']['request'] as Map<String, Object?>;
    prompts.add(request);
    await beforeReply?.call(request['sessionId']! as String);
    return DshHttpResponse(
      200,
      'application/json',
      utf8.encode(
        jsonEncode({
          'type': 'server-response',
          'rpcId': rpc['rpcId'],
          'result': {
            'ok': true,
            'value': {'accepted': true},
          },
        }),
      ),
    );
  }

  String textAt(int index) => ((prompts[index]['content'] as List).single as Map)['text'] as String;
}

class _Client extends DshClient {
  _Client(super.connection);
  final events = <String, StreamController<DshEvent>>{};

  @override
  Stream<DshEvent> watch(String sessionId, {WatchOptions options = const WatchOptions()}) =>
      events.putIfAbsent(sessionId, () => StreamController<DshEvent>.broadcast(sync: true)).stream;

  void emit(String session, DshEvent event) => events[session]!.add(event);

  Future<void> closeEvents() async {
    for (final stream in events.values) {
      await stream.close();
    }
  }
}

const _account = 'deepseek-account';
const _api = 'deepseek-official';
const _providers = [_account, _api, 'custom'];
const _model = 'deepseek-flash';
const _field = 'crossChatMemoryV1';
const _git = '以后只提交，不推送 GitHub';
const _query = '交个 commit';
const _foot = '我上次说脚趾怎么了？';
const _ids = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j'];

class _Fixture {
  final wire = _Wire();
  late final client = _Client(wire);
  final storage = _Storage();
  late final store = AutomaticMemoryStore(enabled: () => true, storage: storage);
  late final ProviderContainer container;
  bool current = true;

  _Fixture({bool supported = true, String? base, bool account = true}) {
    final routes = MemoryRoutes.verify(
      client: client,
      current: () => current,
      account: account ? const ReadListIdentity('account-A') : null,
      hasAppKey: true,
      supportsPromptMemory: supported,
      settings: SettingsDescription.fromJson({
        'namespaces': [
          for (final ns in ['llm-deepseek-account', 'llm-deepseek'])
            {
              'ns': ns,
              'value': {'baseURL': ?base},
            },
        ],
      }),
      credentials: const {
        'DEEPSEEK_BASE_URL': CredentialStatus(configured: false, writable: true),
        'DEEPSEEK_API_KEY': CredentialStatus(configured: true, writable: true, source: 'file'),
      },
    );
    final catalog = ModelCatalog.fromJson({
      'default': {'provider': _account, 'model': _model},
      'routableProviders': _providers,
      'groups': [
        for (final provider in _providers)
          {
            'id': provider,
            'models': [
              {'id': _model},
              {'id': 'deepseek-v4-pro'},
              {'id': 'unknown'},
            ],
          },
      ],
    });
    container = ProviderContainer(
      overrides: [
        activeConnectionProvider.overrideWithValue(AsyncData(HostConnection(client: client, isLocal: true))),
        automaticMemoryStoreProvider.overrideWithValue(store),
        automaticMemoryRoutesProvider.overrideWithValue(AsyncData(routes)),
        aiPersonalizationPrefsProvider.overrideWith(_Prefs.new),
        currentModelCatalogProvider.overrideWithValue(catalog),
        readListIdentityProvider.overrideWithValue(const ReadListIdentity('stamp')),
        workspacesProvider.overrideWithBuild(
          (_, _) => const WorkspacesState(
            status: WorkspacesStatus.ready,
            workspaces: [
              Workspace(
                workspaceId: 'w1',
                path: '/work',
                title: 'alpha',
                sessionIds: ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'],
              ),
              Workspace(workspaceId: 'w2', path: '/work', title: 'beta', sessionIds: ['i']),
            ],
          ),
        ),
        for (final id in _ids) sessionPanelsProvider(id).overrideWithBuild((_, _) => SessionPanels.empty),
      ],
    );
    container.listen(currentModelCatalogProvider, (_, _) {});
    container.listen(workspacesProvider, (_, _) {});
    addTearDown(client.close);
    addTearDown(client.closeEvents);
    addTearDown(container.dispose);
  }

  _Prefs get prefs => container.read(aiPersonalizationPrefsProvider.notifier) as _Prefs;

  ChatController open(
    String id, {
    String provider = _account,
    String? model = _model,
    bool blank = true,
    bool seeded = false,
    Map<String, Object?>? pressure,
    String cwd = '/work',
  }) {
    final chat = chatProvider(id);
    container.listen(chat, (_, _) {});
    final ctl = container.read(chat.notifier);
    client.emit(
      id,
      SessionSnapshotEvent.fromJson(id, {
        'header': {'id': id, 'cwd': cwd, 'isSeeded': seeded},
        'projections': {
          'values': {
            'workingDirectory': cwd,
            'workingDirectoryHost': null,
            'sessionListMetadata': {'blank': blank},
            'modelSelection': {
              'next': model == null ? null : {'provider': provider, 'model': model},
              'lastUsed': null,
            },
            'contextPressure': ?pressure,
          },
        },
      }),
    );
    return ctl;
  }

  Future<void> send(ChatController chat, String text, {bool Function()? deliveryAllowed}) async {
    expect(await chat.send(text, allowCrossChatMemory: true, deliveryAllowed: deliveryAllowed), isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(wire.textAt(wire.prompts.length - 1), text);
  }

  String? get context => wire.prompts.last[_field] as String?;
}

void main() {
  test('automatic memory requires the installed bundle patch and normal mode', () {
    final fields = {
      'bundledVersion': 'native-0.3.0-rc.4-123456789abcdef0',
      'installedVersion': 'native-0.3.0-rc.4-123456789abcdef0',
      'bundledPromptMemory': true,
    };
    expect(RuntimeStatus.fromMap(fields).supportsPromptMemory, isTrue);
    for (final entry in <Map<String, Object?>>[
      {'mode': 'safe'},
      {'installedVersion': 'previous'},
      {'installedVersion': null, 'bundledVersion': null},
      {'bundledPromptMemory': false},
      {'bundledPromptMemory': 'true'},
    ]) {
      expect(RuntimeStatus.fromMap({...fields, ...entry}).supportsPromptMemory, isFalse);
    }
    expect(RuntimeStatus.fromMap({}).supportsPromptMemory, isFalse);
  });

  TestWidgetsFlutterBinding.ensureInitialized();

  test('a same-scope refresh and turn/start before ACK do not lose a newly accepted fact', () async {
    final f = _Fixture();
    final a = f.open('a', model: null);
    f.wire.beforeReply = (id) async {
      if (id != 'a') return;
      f.open('a', blank: false);
      f.client.emit('a', TurnStartedEvent(0, DateTime.now(), const {}, turn: 1));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(f.container.read(chatProvider('a')).running, isTrue);
    };
    await f.send(a, _git);
    expect(f.storage.data, contains('不推送'));
    expect(f.context, isNull);
    await f.send(f.open('b', model: null), _query);
    final payload = jsonDecode(f.context!) as Map;
    expect(payload['provider'], _account);
    expect(payload['model'], _model);
    expect(payload['items'].single['key'], 'pushPolicy');
    expect(f.container.read(chatProvider('b')).pending.single.text, _query);
  });

  test('generic questions, unknown or full windows, seeded and nonblank chats do not read', () async {
    final f = _Fixture();
    await f.send(f.open('a'), _git);
    final reads = f.storage.reads;
    await f.send(f.open('b'), 'Python 字典怎么排序？');
    await f.send(f.open('c', pressure: {'contextWindow': 32768, 'projectedTokens': 32760}), _query);
    await f.send(f.open('d', seeded: true), _query);
    await f.send(f.open('e', blank: false), _query);
    await f.send(f.open('f', provider: 'custom'), _query);
    await f.send(f.open('g', model: 'unknown'), _query);
    await f.send(f.open('h'), '帮我给 beta 项目交个 commit');
    await f.send(f.open('j'), _query);
    expect(f.storage.reads, reads);
    await f.send(f.open('i'), _query);
    expect(f.wire.prompts.every((p) => !p.containsKey(_field)), isTrue);
  });

  test('sensitive facts stay local until explicit consent and are checked at handoff', () async {
    final f = _Fixture();
    await f.send(f.open('a'), '我有甲沟炎');
    expect(f.storage.data, contains('甲沟炎'));
    final reads = f.storage.reads;
    await f.send(f.open('b'), _foot);
    expect(f.storage.reads, reads);
    f.prefs.change(sensitive: true);
    await f.send(f.open('c'), _foot);
    expect(f.context, contains('甲沟炎'));
    await f.send(
      f.open('d'),
      _foot,
      deliveryAllowed: () {
        f.prefs.change();
        return true;
      },
    );
    expect(f.context, isNull);
    await f.send(f.open('e'), '我没有甲沟炎');
    f.prefs.change(sensitive: true);
    await f.send(f.open('f'), _foot);
    expect(f.context, isNull);
  });

  test('RPC tracing cannot retain memory, including if attached at handoff', () async {
    final f = _Fixture();
    await f.send(f.open('a'), _git);
    final traces = <DshTraceEntry>[];
    await f.send(
      f.open('b'),
      _query,
      deliveryAllowed: () {
        f.wire.tracer = traces.add;
        return true;
      },
    );
    expect(f.context, isNull);
    final reads = f.storage.reads;
    await f.send(f.open('c'), _query);
    expect(f.storage.reads, reads);
    expect(traces, isNotEmpty);
    expect(jsonEncode(traces), isNot(contains(_field)));
  });

  test('Python package preferences follow the workspace, not an arbitrary named repo', () async {
    final f = _Fixture();
    await f.send(f.open('a'), '以后 Python 项目用 uv');
    await f.send(f.open('b'), '帮我创建一个 Python 项目');
    expect(f.context, contains('uv'));
    await f.send(f.open('i'), 'Python 怎么安装依赖？');
    expect(f.context, isNull);
  });

  test('a proven app key has a separate RAM-only scope', () async {
    final f = _Fixture(account: false);
    await f.send(f.open('a', provider: _api), _git);
    await f.send(f.open('b', provider: _api), _query);
    expect(f.context, contains('不推送'));
    await f.send(f.open('c'), _query);
    expect(f.context, isNull);
    expect(f.storage.data, isNull);
    expect(f.storage.reads, 0);
  });

  test('untrusted base URL or old engine never receives transient data', () async {
    final custom = _Fixture(base: 'https://example.invalid');
    await custom.send(custom.open('a'), _git);
    await custom.send(custom.open('b', provider: _api), _git);
    expect(custom.storage.reads, 0);
    final old = _Fixture(supported: false);
    await old.send(old.open('a'), _git);
    expect(old.storage.data, contains('不推送'));
    final reads = old.storage.reads;
    await old.send(old.open('b'), _query);
    expect(old.storage.reads, reads);
    expect(old.context, isNull);
  });

  test('non-composer sends, rejected drafts and explicit retries never capture', () async {
    final f = _Fixture();
    expect(await f.open('a').send(_git), isTrue);
    expect(await f.open('b').send(_git, allowCrossChatMemory: true, beforeDeliver: (_) async => false), isFalse);
    expect(await f.open('c').send(_git, allowCrossChatMemory: true, originalRequestId: 'old-id'), isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(f.storage.reads, 0);
    expect(f.storage.data, isNull);
  });

  test('clear during the storage read drops the candidate, not the user message', () async {
    final f = _Fixture();
    await f.send(f.open('a'), _git);
    final gate = Completer<void>();
    f.storage.delay = gate.future;
    f.storage.started = Completer<void>();
    final send = f.send(f.open('b'), _query);
    await f.storage.started!.future.timeout(const Duration(seconds: 2));
    final clear = f.store.clear();
    gate.complete();
    await send;
    expect(await clear, isTrue);
    expect(f.context, isNull);
  });

  testWidgets('first send cannot acquire a new consent after session creation starts', (tester) async {
    final f = _Fixture();
    late WidgetRef ref;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: f.container,
        child: Consumer(
          builder: (context, value, child) {
            ref = value;
            return const SizedBox();
          },
        ),
      ),
    );
    final cleared = composerMemoryConsent(ref, _git)!;
    expect(cleared(), isTrue);
    await f.store.clear();
    expect(cleared(), isFalse);
    final changed = composerMemoryConsent(ref, _git)!;
    f.current = false;
    expect(changed(), isFalse);
    expect(composerMemoryConsent(ref, _git), isNull);
    expect(f.storage.reads, 0);
  });

  test('overlapping corrections persist in user order, not RPC acknowledgement order', () async {
    final f = _Fixture();
    final gate = Completer<void>();
    final started = Completer<void>();
    f.wire.beforeReply = (id) async {
      if (id == 'a') {
        started.complete();
        await gate.future;
      }
    };
    final first = f.open('a').send('以后回复请简短', allowCrossChatMemory: true);
    await started.future;
    await f.send(f.open('b'), '以后回复请详细');
    final recall = f.send(f.open('c'), '帮我写一份报告');
    gate.complete();
    expect(await first, isTrue);
    await recall;
    expect(f.context, contains('详细回复'));
    expect(f.context, isNot(contains('简短回复')));
  });
}
