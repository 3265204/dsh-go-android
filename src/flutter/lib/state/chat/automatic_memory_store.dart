import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../secrets/secure_storage.dart';
import '../settings/ai_personalization_prefs.dart';
import 'automatic_memory_policy.dart';

// App startup reads all credentials from the default vault, even when memory is off.
const _memoryVault = AppSecureStorage(
  FlutterSecureStorage(aOptions: AndroidOptions(storageNamespace: 'dsh_automatic_memory', resetOnError: false)),
);
const _storageKey = 'dsh_automatic_memory_v1';
const _maxRecords = 96;
const _maxEvidence = _maxRecords * 2;
const _maxBytes = 128 * 1024;
final _digestPattern = RegExp(r'^[a-f0-9]{64}$');

String _digest(List<String> fields) => sha256.convert(utf8.encode(jsonEncode(fields))).toString();

/// The caller proves the account and workspace. Only opaque identifiers and
/// policy-validated values belong in this store, never prompts or credentials.
final automaticMemoryStoreProvider = Provider<AutomaticMemoryStore>((ref) {
  final enabled = aiPersonalizationPrefsProvider.select((p) => p.loaded && p.crossChatMemoryEnabled);
  final memory = AutomaticMemoryStore(enabled: () => ref.mounted && ref.read(enabled));
  ref.listen(enabled, (_, _) => memory.invalidate());
  ref.listen(aiPersonalizationPrefsProvider.select((p) => p.allowSensitiveMemoryForCloud), (_, _) {
    memory._sensitiveEpoch++;
  });
  ref.onDispose(memory.invalidate);
  return memory;
});

typedef _Key = (String scope, String key);

class _Record {
  const _Record(this.scope, this.session, this.message, this.revision, this.value);

  final String scope;
  final String session;
  final String message;
  final int revision;
  final MemoryUpdate value;

  _Key get id => (scope, value.key);

  factory _Record.decode(Map<String, dynamic> row) {
    final value = MemoryUpdate(
      topic: MemoryTopic.values.byName(row['topic'] as String),
      key: row['key'] as String,
      kind: row['kind'] as String,
      text: row['text'] as String?,
    );
    final record = _Record(
      row['scope'] as String,
      row['session'] as String,
      row['message'] as String,
      row['revision'] as int,
      value,
    );
    if (row.length != 8 ||
        !row.containsKey('text') ||
        ![record.scope, record.session, record.message].every(_digestPattern.hasMatch) ||
        record.revision <= 0 ||
        !isValidMemoryUpdate(value)) {
      throw const FormatException();
    }
    return record;
  }

  Map<String, Object?> toJson() => {
    'scope': scope,
    'session': session,
    'message': message,
    'revision': revision,
    'topic': value.topic.name,
    'key': value.key,
    'kind': value.kind,
    'text': value.text,
  };
}

class _Ledger {
  const _Ledger([this.records = const [], this.evidence = const []]);

  // Keep only current values, including explicit holds. Receipt hashes outlive
  // replaced values so a replay cannot undo a later correction.
  final List<_Record> records;
  final List<String> evidence;

  factory _Ledger.decode(String? raw) {
    if (raw == null) return const _Ledger();
    if (raw.length > _maxBytes || utf8.encode(raw).length > _maxBytes) throw const FormatException();
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final rows = data['records'] as List;
    final evidence = (data['evidence'] as List).cast<String>();
    if (data['version'] != 1 ||
        rows.length > _maxRecords ||
        evidence.length > _maxEvidence ||
        !evidence.every(_digestPattern.hasMatch)) {
      throw const FormatException();
    }
    final records = [for (final row in rows) _Record.decode(row as Map<String, dynamic>)];
    final keys = <_Key>{};
    int? last;
    for (final record in records) {
      if (!keys.add(record.id) || (last != null && record.revision > last)) throw const FormatException();
      last = record.revision;
    }
    return _Ledger(records, evidence);
  }

  String encode() {
    final raw = jsonEncode({'version': 1, 'records': records, 'evidence': evidence});
    if (utf8.encode(raw).length > _maxBytes) throw const FormatException();
    return raw;
  }

  _Ledger apply(String scope, String session, String message, Map<String, MemoryUpdate> changes) {
    if (evidence.contains(message) || records.any((r) => r.message == message)) return this;
    final revision = records.isEmpty ? 1 : records.first.revision + 1;
    final next = [
      for (final value in changes.values) _Record(scope, session, message, revision, value),
      for (final record in records)
        if (record.scope != scope || !changes.containsKey(record.value.key)) record,
    ];
    if (next.length > _maxRecords) {
      // Evict whole revisions rather than keeping one part of an older decision.
      final cutoff = next[_maxRecords].revision;
      next.removeWhere((record) => record.revision <= cutoff);
    }
    return _Ledger(next, [message, ...evidence.take(_maxEvidence - 1)]);
  }
}

/// Single-writer store. An epoch is captured before a send and checked again
/// at dispatch. Only the verified account route can persist across launches.
class AutomaticMemoryStore {
  AutomaticMemoryStore({required this._enabled, this._storage = _memoryVault});

  final bool Function() _enabled;
  final AppSecureStorage _storage;
  Future<void> _tail = Future.value();
  _Ledger _temporary = const _Ledger();
  // If repeated failures exceed the record cap, suppress all durable reads until clear.
  Set<_Key>? _uncertain = {};
  Object? _clearBarrier;
  int _epoch = 0;
  int _sensitiveEpoch = 0;

  int get epoch => _epoch;
  int get sensitiveEpoch => _sensitiveEpoch;
  bool allows(int epoch) => epoch == _epoch && _clearBarrier == null && _enabled();

  void invalidate() {
    _epoch++;
    _temporary = const _Ledger();
  }

  bool _active(int epoch, bool Function() stillCurrent) {
    try {
      return allows(epoch) && stillCurrent();
    } catch (_) {
      return false;
    }
  }

  Future<T> _serial<T>(T fallback, Future<T> Function() run) {
    final next = _tail.then((_) async {
      try {
        return await run();
      } catch (_) {
        // Never log storage exceptions or interfere with the user's send.
        return fallback;
      }
    });
    _tail = next.then<void>((_) {});
    return next;
  }

  /// Atomic per accepted message. A null value suspends just that key,
  /// replacing its old text rather than exposing the previous revision.
  Future<bool> apply({
    required String scope,
    required bool durable,
    required String sessionId,
    required String messageId,
    required Iterable<MemoryUpdate> updates,
    required int epoch,
    required bool Function() stillCurrent,
  }) {
    if (scope.trim().isEmpty || sessionId.trim().isEmpty || messageId.trim().isEmpty || !_active(epoch, stillCurrent)) {
      return Future.value(false);
    }
    final changes = <String, MemoryUpdate>{};
    for (final value in updates) {
      if (!isValidMemoryUpdate(value)) return Future.value(false);
      final old = changes[value.key];
      changes[value.key] = old == null || old.text == value.text
          ? value
          : MemoryUpdate(topic: value.topic, key: value.key, kind: value.kind, text: null);
    }
    if (changes.isEmpty || changes.length > _maxRecords) return Future.value(false);
    final owner = _digest([scope]);
    final session = _digest([scope, sessionId]);
    final message = _digest([scope, sessionId, messageId]);
    return _serial(false, () async {
      if (!_active(epoch, stillCurrent)) return false;
      if (!durable) {
        _temporary = _temporary.apply(owner, session, message, changes);
        return true;
      }
      final touched = changes.keys.map((key) => (owner, key));
      try {
        final raw = await _storage.read(key: _storageKey);
        if (!_active(epoch, stillCurrent)) return false;
        final previous = _Ledger.decode(raw);
        final next = previous.apply(owner, session, message, changes);
        if (identical(previous, next)) return true;
        await _storage.write(key: _storageKey, value: next.encode());
        if (!_active(epoch, stillCurrent)) {
          // A native write cannot be cancelled. Undo it before any later
          // read, unless a queued device clear will delete the entire value.
          if (_clearBarrier == null) await _storage.write(key: _storageKey, value: raw);
          return false;
        }
        _uncertain?.removeAll(touched);
        return true;
      } catch (_) {
        // A failed correction must not silently reactivate an obsolete value.
        _uncertain?.addAll(touched);
        if ((_uncertain?.length ?? 0) > _maxRecords) _uncertain = null;
        return false;
      }
    });
  }

  /// Topics have already been admitted for the current destination. Empty
  /// lookups and unproven identities must not open secure storage.
  Future<List<MemoryUpdate>> read({
    required String scope,
    required bool durable,
    required String sessionId,
    required Iterable<MemoryTopic> topics,
    required int epoch,
    required bool Function() stillCurrent,
  }) {
    if (scope.trim().isEmpty || sessionId.trim().isEmpty || !_active(epoch, stillCurrent)) {
      return Future.value(const []);
    }
    final admitted = topics.toSet();
    if (admitted.isEmpty) return Future.value(const []);
    final owner = _digest([scope]);
    final session = _digest([scope, sessionId]);
    return _serial<List<MemoryUpdate>>(const [], () async {
      if (!_active(epoch, stillCurrent)) return const [];
      final ledger = durable ? _Ledger.decode(await _storage.read(key: _storageKey)) : _temporary;
      if (!_active(epoch, stillCurrent)) return const [];
      return [
        for (final record in ledger.records)
          if (record.scope == owner &&
              admitted.contains(record.value.topic) &&
              record.session != session &&
              record.value.text != null &&
              (!durable || _uncertain?.contains(record.id) == false))
            record.value,
      ];
    });
  }

  /// Revoke in-flight reads immediately, then delete all identities after
  /// any pending native write. A failed clear stays closed until retried.
  Future<bool> clear() {
    invalidate();
    final ticket = _clearBarrier = Object();
    return _serial(false, () async {
      await _storage.delete(key: _storageKey);
      _uncertain = {};
      if (identical(ticket, _clearBarrier)) _clearBarrier = null;
      return true;
    });
  }
}
