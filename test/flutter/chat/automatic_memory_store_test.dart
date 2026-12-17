import 'dart:async';
import 'dart:convert';

import 'package:dsh_app/secrets/secure_storage.dart';
import 'package:dsh_app/state/chat/automatic_memory_policy.dart';
import 'package:dsh_app/state/chat/automatic_memory_store.dart';
import 'package:dsh_app/state/settings/ai_personalization_prefs.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Storage extends AppSecureStorage {
  String? data;
  int reads = 0;
  int writes = 0;
  int deletes = 0;
  bool failWrite = false;
  bool failDelete = false;
  Future<void> Function()? beforeRead;
  Future<void> Function()? beforeWrite;
  final keys = <String>{};

  @override
  Future<String?> read({required String key}) async {
    reads++;
    keys.add(key);
    await beforeRead?.call();
    return data;
  }

  @override
  Future<void> write({required String key, required String? value}) async {
    writes++;
    keys.add(key);
    await beforeWrite?.call();
    if (failWrite) throw StateError('unavailable');
    data = value;
  }

  @override
  Future<void> delete({required String key}) async {
    deletes++;
    keys.add(key);
    if (failDelete) throw StateError('unavailable');
    data = null;
  }
}

const _scope = 'signed-account-a/test-project';
const _source = 'source-session';
const _message = 'first-message';
const _git = MemoryUpdate(topic: MemoryTopic.git, key: 'pushPolicy', kind: 'restriction', text: '只在本地提交，不推送到远端。');
const _hold = MemoryUpdate(topic: MemoryTopic.git, key: 'pushPolicy', kind: 'restriction', text: null);
const _style = MemoryUpdate(topic: MemoryTopic.git, key: 'commitStyle', kind: 'convention', text: '提交标题使用中文。');
const _foot = MemoryUpdate(
  topic: MemoryTopic.healthFoot,
  key: 'footHistory',
  kind: 'selfReport',
  text: '用户曾自述有甲沟炎，未核实，不代表当前病情。',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Storage storage;
  late AutomaticMemoryStore store;
  late bool enabled;
  late bool current;

  AutomaticMemoryStore create() => AutomaticMemoryStore(enabled: () => enabled, storage: storage);
  setUp(() {
    storage = _Storage();
    enabled = current = true;
    store = create();
  });

  Future<bool> save(
    List<MemoryUpdate> changes, {
    String scope = _scope,
    String session = _source,
    String message = _message,
    bool durable = true,
    int? epoch,
  }) => store.apply(
    scope: scope,
    durable: durable,
    sessionId: session,
    messageId: message,
    updates: changes,
    epoch: epoch ?? store.epoch,
    stillCurrent: () => current,
  );

  Future<List<String>> read({
    String scope = _scope,
    String session = 'other-session',
    bool durable = true,
    List<MemoryTopic> topics = const [MemoryTopic.git],
    int? epoch,
  }) async => [
    for (final item in await store.read(
      scope: scope,
      durable: durable,
      sessionId: session,
      topics: topics,
      epoch: epoch ?? store.epoch,
      stillCurrent: () => current,
    ))
      item.key,
  ];

  test('Android stores memory separately from the startup credential scan', () async {
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <(String, String)>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      final options = call.arguments['options'] as Map;
      calls.add((call.method, options['storageNamespace'] as String));
      return call.method == 'readAll' ? <String, String>{} : null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    store = AutomaticMemoryStore(enabled: () => enabled);
    expect(await save([_git]), isTrue);
    expect(await store.clear(), isTrue);
    await const AppSecureStorage().readAll();
    expect(calls, [
      ('read', 'dsh_automatic_memory'),
      ('write', 'dsh_automatic_memory'),
      ('delete', 'dsh_automatic_memory'),
      ('readAll', ''),
    ]);
  });

  test('no consent, no admitted topic, stale proof or missing identity never opens storage', () async {
    enabled = false;
    expect(await save([_git]), isFalse);
    expect(await read(), isEmpty);
    enabled = true;
    current = false;
    final unprovenSave = save([_git]);
    final unprovenRead = read();
    current = true;
    expect(await unprovenSave, isFalse);
    expect(await unprovenRead, isEmpty);
    expect(await save([_git], scope: ' '), isFalse);
    expect(await save([_git], message: ''), isFalse);
    expect(await save([_git], session: ''), isFalse);
    expect(await save([]), isFalse);
    expect(await read(scope: ''), isEmpty);
    expect(await read(session: ''), isEmpty);
    expect(await read(topics: const []), isEmpty);
    expect(storage.keys, isEmpty);
  });

  test(
    'only canonical values and hashed evidence survive restart; topics, accounts and projects stay separate',
    () async {
      expect(await save([_git, _foot]), isTrue);
      expect(storage.writes, 1);
      for (final raw in [_scope, _source, _message]) {
        expect(storage.data, isNot(contains(raw)));
      }
      final saved = jsonDecode(storage.data!) as Map;
      expect(saved['version'], 1);
      expect((saved['records'] as List).map((row) => row['revision']), [1, 1]);
      store = create();
      expect(await read(), [_git.key]);
      expect(await read(session: _source), isEmpty);
      expect(await read(scope: 'signed-account-b/test-project'), isEmpty);
      expect(await read(scope: 'signed-account-a/another-project'), isEmpty);
      expect(await read(topics: [MemoryTopic.python]), isEmpty);
      expect(await read(topics: [MemoryTopic.healthFoot]), [_foot.key]);
      expect(await save([_style], scope: 'signed-account-b/test-project'), isTrue);
      expect(await read(scope: 'signed-account-b/test-project'), [_style.key]);
      expect(await read(), [_git.key]);
      expect(storage.keys, hasLength(1));
    },
  );

  test('unverified values reject the entire batch without reads or partial writes', () async {
    const forged = MemoryUpdate(topic: MemoryTopic.git, key: 'pushPolicy', kind: 'restriction', text: 'raw message');
    expect(await save([_style, forged]), isFalse);
    expect(storage.keys, isEmpty);
    expect(await save([_style, _git]), isTrue);
    storage.data = storage.data!.replaceFirst(_git.text!, 'raw message');
    expect(await read(), isEmpty);
    expect(await save([_hold], message: 'correction'), isFalse);
    expect(storage.writes, 1);
  });

  test('unknown versions, duplicate heads and oversized payloads leave existing data untouched', () async {
    await save([_style]);
    final data = jsonDecode(storage.data!) as Map;
    for (final raw in [
      jsonEncode({...data, 'version': 2}),
      jsonEncode({
        ...data,
        'records': [...data['records'] as List, ...data['records'] as List],
      }),
      'x' * (128 * 1024 + 1),
    ]) {
      storage.data = raw;
      expect(await read(), isEmpty);
      expect(await save([_git], message: 'change'), isFalse);
      expect(storage.data, raw);
    }
    expect(storage.writes, 1);
  });

  test('a hold affects one key; replay, duplicate events and same-session filtering cannot restore it', () async {
    expect(await save([_git, _style, _git]), isTrue);
    expect(await save([_hold], message: 'hold', session: 'editing-session'), isTrue);
    expect(await read(), [_style.key]);
    expect(await read(session: 'editing-session'), [_style.key]);
    store = create();
    expect(await save([_git, _style]), isTrue);
    expect(storage.writes, 2);
    expect(await read(), [_style.key]);
    final saved = jsonDecode(storage.data!) as Map;
    expect((saved['records'] as List).map((row) => row['revision']), [2, 1]);
    expect(storage.data!, isNot(contains(_git.text!)));
    expect(await save([_git], message: 'new-policy'), isTrue);
    expect(await read(), [_git.key, _style.key]);
    expect(await save([_git, _hold, _git], message: 'ambiguous'), isTrue);
    expect(await read(), [_style.key]);
  });

  test('concurrent accepted writes serialize without lost updates or duplicate revisions', () async {
    final writes = await Future.wait([
      save([_git]),
      save([_style], message: 'style'),
      save([_git]),
    ]);
    expect(writes, everyElement(isTrue));
    expect(storage.writes, 2);
    expect(await read(), [_style.key, _git.key]);
  });

  test('failed correction suppresses only affected keys until a fresh verified change', () async {
    await save([_git, _style]);
    storage.failWrite = true;
    expect(await save([_hold], message: 'failed'), isFalse);
    expect(await read(), [_style.key]);
    storage.failWrite = false;
    expect(await save([_git], message: 'reaffirmed'), isTrue);
    expect(await read(), [_git.key, _style.key]);
  });

  test('ephemeral identity never falls through to disk or another connection', () async {
    expect(await save([_git], durable: false), isTrue);
    expect(await read(durable: false), [_git.key]);
    expect(await read(durable: false, scope: 'new-nonce'), isEmpty);
    expect(storage.keys, isEmpty);
    expect(await read(), isEmpty);
    expect(await save([_style]), isTrue);
    expect(await read(durable: false), [_git.key]);
    store.invalidate();
    expect(await read(durable: false), isEmpty);
    expect(await read(), [_style.key]);
  });

  test('proof loss during I/O cancels pending read and mutation', () async {
    await save([_git]);
    storage.beforeRead = () async => current = false;
    expect(await read(), isEmpty);
    current = true;
    expect(await save([_style], message: 'pending'), isFalse);
    expect(storage.writes, 1);
    storage.beforeRead = null;
    current = true;
    storage.beforeWrite = () async => enabled = false;
    expect(await save([_style], message: 'late'), isFalse);
    enabled = true;
    expect(await read(), [_git.key]);
  });

  test('clear is a barrier for pending writes, queued reads, dispatch, all identities and RAM', () async {
    await save([_git], durable: false);
    await save([_git], scope: 'other-account');
    final epoch = store.epoch;
    final started = Completer<void>();
    final finish = Completer<void>();
    storage.beforeWrite = () {
      started.complete();
      return finish.future;
    };
    final pending = save([_style]);
    await started.future;
    final queued = read();
    final clear = store.clear();
    expect(store.allows(epoch), isFalse);
    expect(store.allows(store.epoch), isFalse);
    finish.complete();
    expect(await pending, isFalse);
    expect(await queued, isEmpty);
    expect(await clear, isTrue);
    expect(storage.data, isNull);
    expect(await read(durable: false), isEmpty);
    expect(await save([_style], epoch: epoch), isFalse);
    expect(storage.deletes, 1);
    expect(storage.keys, hasLength(1));
  });

  test('a clear requested during a read revokes previously prepared results', () async {
    await save([_git]);
    final started = Completer<void>();
    final finish = Completer<void>();
    storage.beforeRead = () {
      started.complete();
      return finish.future;
    };
    final reading = read();
    await started.future;
    final clear = store.clear();
    finish.complete();
    expect(await reading, isEmpty);
    expect(await clear, isTrue);
    expect(storage.data, isNull);
  });

  test('explicit clear works while disabled; failed deletion stays closed until retry', () async {
    await save([_git]);
    enabled = false;
    storage.failDelete = true;
    expect(await store.clear(), isFalse);
    enabled = true;
    expect(await read(), isEmpty);
    expect(await save([_style], message: 'late'), isFalse);
    expect(storage.reads, 1);
    storage.failDelete = false;
    expect(await store.clear(), isTrue);
    expect(await read(), isEmpty);
    expect(storage.data, isNull);
  });

  test('bounded ledger evicts oldest records without truncating the newest unit', () async {
    for (var i = 0; i < 200; i++) {
      expect(await save([_git, _style], scope: 'project-$i'), isTrue);
    }
    final data = jsonDecode(storage.data!) as Map;
    expect(data['records'], hasLength(96));
    expect(data['evidence'], hasLength(192));
    expect(utf8.encode(storage.data!).length, lessThan(128 * 1024));
    expect(await read(scope: 'project-0'), isEmpty);
    expect(await read(scope: 'project-199'), [_git.key, _style.key]);
    expect(await read(scope: 'project-152'), [_git.key, _style.key]);
    await save([_foot]);
    expect(await read(scope: 'project-152'), isEmpty);
    expect(await read(scope: 'project-153'), [_git.key, _style.key]);
  });

  test('provider changes revoke only the corresponding handoff permission', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final memory = container.read(automaticMemoryStoreProvider);
    final prefs = container.read(aiPersonalizationPrefsProvider.notifier);
    expect(memory.allows(memory.epoch), isFalse);
    await Future<void>.delayed(Duration.zero);
    expect(await prefs.set(AiPersonalizationOption.crossChatMemory, true), isTrue);
    final epoch = memory.epoch;
    expect(memory.allows(epoch), isTrue);
    final sensitiveEpoch = memory.sensitiveEpoch;
    expect(await prefs.set(AiPersonalizationOption.sensitiveMemoryForCloud, true), isTrue);
    expect(await prefs.set(AiPersonalizationOption.sensitiveMemoryForCloud, false), isTrue);
    expect(memory.sensitiveEpoch, isNot(sensitiveEpoch));
    expect(memory.allows(epoch), isTrue);
    expect(await prefs.set(AiPersonalizationOption.crossChatMemory, false), isTrue);
    expect(await prefs.set(AiPersonalizationOption.crossChatMemory, true), isTrue);
    expect(memory.allows(epoch), isFalse);
  });
}
