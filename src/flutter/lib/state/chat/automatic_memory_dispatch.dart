import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../content/workspaces_state.dart';
import '../plugins/models_state.dart';
import '../session/read_list_cache.dart';
import '../session/read_list_identity.dart';
import '../settings/ai_personalization_prefs.dart';
import 'automatic_memory_policy.dart';
import 'automatic_memory_route.dart';
import 'automatic_memory_store.dart';

typedef _Scope = ({String key, bool durable, String provider, String model, MemoryCapacity capacity});
typedef MemoryHandoff = String? Function();

/// Creating a chat can await setup and the first snapshot. Later opt-in must
/// never turn an earlier send into a source, nor undo a clear during setup.
bool Function()? composerMemoryConsent(WidgetRef ref, String text) {
  try {
    final proof = ref.read(automaticMemoryRoutesProvider);
    final routes = proof.value;
    if (proof.isLoading || proof.hasError || routes == null || !routes.current()) return null;
    final store = ref.read(automaticMemoryStoreProvider);
    final epoch = store.epoch;
    final sensitive = store.sensitiveEpoch;
    if (!store.allows(epoch)) return null;
    return () {
      try {
        return routes.current() &&
            store.allows(epoch) &&
            (sensitive == store.sensitiveEpoch || classifyMemoryQuery(text)?.sensitive != true);
      } catch (_) {
        return false;
      }
    };
  } catch (_) {
    return null;
  }
}

/// Reserve corrections before dispatch. ACKs can arrive in reverse order in
/// two open chats; don't expose the old record while either is outstanding.
class _SendOrder {
  final pending = <String, Future<void>>{};
  final _reads = <String, Set<Object>>{};

  ({bool Function() active, void Function(bool) release}) guard(String scope) {
    final readers = _reads.putIfAbsent(scope, () => {});
    final token = Object();
    readers.add(token);
    return (
      active: () => readers.contains(token),
      release: (_) {
        if (readers.remove(token) && readers.isEmpty) _reads.remove(scope);
      },
    );
  }

  void Function(bool) reserve(String scope, Future<void> Function() write) {
    _reads.remove(scope)?.clear();
    final accepted = Completer<bool>();
    final prior = pending[scope];
    late final Future<void> next;
    next = pending[scope] = (() async {
      try {
        if (prior != null) await prior;
        if (await accepted.future) await write();
      } catch (_) {
        // Optional personalization must not affect delivery of the prompt.
      } finally {
        if (identical(pending[scope], next)) pending.remove(scope);
      }
    })();
    return accepted.complete;
  }
}

final _sendOrder = Provider((ref) => _SendOrder());

bool _projectOnly(MemoryTopic topic) =>
    topic == MemoryTopic.git || topic == MemoryTopic.build || topic == MemoryTopic.python;

final _namedProject = RegExp(
  r'(?:\b(?:project|repo|workspace)\s+|(?:项目|仓库|工作区)[：: ]+)([\w.-]+)|'
  r'([\w.-]+)\s*(?:仓库|项目|工作区)',
  caseSensitive: false,
);

bool _matchesProject(Workspace workspace, String text) {
  final names = {workspace.title.toLowerCase(), workspace.path.split('/').last.toLowerCase()};
  for (final match in _namedProject.allMatches(text)) {
    final named = (match[1] ?? match[2]!).toLowerCase();
    if (match[2] != null && named == 'python') continue; // “Python 项目” describes the language.
    if (!names.contains(named)) return false;
  }
  return true;
}

_Scope? _scope(
  Ref ref,
  MemoryRoutes routes,
  SessionSnapshotEvent snapshot,
  ModelSelection? selected,
  String text,
  bool project,
) {
  final header = snapshot.header;
  final cwd = header.cwd;
  final projections = snapshot.projections;
  if (header.id != snapshot.sessionId ||
      header.isSeeded ||
      header.parentSession != null ||
      header.origin != null ||
      cwd == null ||
      !cwd.startsWith('/') ||
      cwd.length > 4096 ||
      projections.values['workingDirectory'] != cwd ||
      projections.values['workingDirectoryHost'] != null ||
      !ref.exists(currentModelCatalogProvider) ||
      !ref.exists(workspacesProvider)) {
    return null;
  }
  final registry = ref.read(workspacesProvider);
  if (!registry.ready ||
      registry.archivedSessionIds.contains(header.id) ||
      !ref.read(readListCacheProvider).current(registry, ref.read(readListIdentityProvider), routes.client)) {
    return null;
  }
  final memberships = registry.workspaces.where((w) => w.sessionIds.contains(header.id)).take(2).toList();
  if (memberships.length > 1 || project && memberships.isEmpty) return null;
  final workspace = memberships.firstOrNull;
  if (workspace != null &&
      (workspace.workspaceId.trim().isEmpty || workspace.path != cwd || project && !_matchesProject(workspace, text))) {
    return null;
  }

  // RC4 follows the live catalog default only until a selection or request
  // has been recorded. Never consult a display cache or pick a similar name.
  final catalog = ref.read(currentModelCatalogProvider);
  final choice = projections.values['modelSelection'];
  final followsDefault =
      projections.blank == true &&
      choice is Map &&
      choice.containsKey('next') &&
      choice['next'] == null &&
      choice['lastUsed'] == null;
  final model = findModel(catalog, selected ?? (followsDefault ? catalog?.defaultSelection : null));
  if (model == null ||
      catalog == null ||
      !catalog.routableProviders.contains(model.provider) ||
      catalog.failures.any((f) => f.provider == model.provider)) {
    return null;
  }
  final capacity = routes.capacities[(model.provider, model.id)];
  final durable = model.provider == 'deepseek-account';
  final identity = durable ? routes.account : routes.temporary;
  if (identity == null || capacity == null) return null;
  final key = ReadListIdentity.of([
    'automatic-memory-v1',
    identity.digest,
    workspace?.workspaceId,
    cwd,
    model.provider,
    model.id,
    projections.agentPreset ?? header.agentPreset,
  ]).digest;
  return (key: key, durable: durable, provider: model.provider, model: model.id, capacity: capacity);
}

int _budget(MemoryCapacity capacity, SessionProjections projections, String text) {
  final pressure = projections.values['contextPressure'];
  if (pressure != null && pressure is! Map) return 0;
  final values = pressure is Map ? pressure : const {};
  final window = values['contextWindow'] ?? capacity.window;
  final used = values['pressureTokens'] ?? 0;
  final estimate = values['projectedTokens'] ?? 0;
  if (window is! int || used is! int || estimate is! int || window <= 0 || used < 0 || estimate < 0) return 0;
  final limit = min(capacity.window, window);
  // Leave room for the entire response, tools and system prompt. Charge an
  // entire token per UTF-8 byte, reserving 384 bytes for the engine wrapper.
  final headroom = limit - max(used, estimate) - capacity.output - max(32768, limit ~/ 4) - utf8.encode(text).length;
  return (headroom - 384).clamp(0, 640).toInt();
}

/// Exactly one fresh composer send. The returned callback is rechecked inside
/// the RPC handoff, never replayed by retries, edits or queue moves.
class AutomaticMemoryDispatch {
  const AutomaticMemoryDispatch._({this.settle, this.recall});

  final void Function(bool accepted)? settle;
  final Future<MemoryHandoff?> Function()? recall;

  static AutomaticMemoryDispatch? begin({
    required Ref ref,
    required DshClient client,
    required String sessionId,
    required String messageId,
    required String text,
    required SessionSnapshotEvent? Function() snapshot,
    required ModelSelection? Function() selected,
    required bool Function() blank,
  }) {
    try {
      final prefs = ref.read(aiPersonalizationPrefsProvider);
      if (!prefs.loaded || !prefs.crossChatMemoryEnabled || text.startsWith('/')) return null;
      final updates = extractMemoryChanges(text);
      final topic = updates.isEmpty && blank() ? classifyMemoryQuery(text) : null;
      if (updates.isEmpty && (topic == null || topic.sensitive && !prefs.allowSensitiveMemoryForCloud)) return null;
      final value = ref.read(automaticMemoryRoutesProvider);
      final routes = value.value;
      if (value.isLoading ||
          value.hasError ||
          routes == null ||
          !routes.current() ||
          !identical(routes.client, client) ||
          client.subagentRoute(sessionId) != null) {
        return null;
      }
      final baseline = snapshot();
      if (baseline == null || baseline.sessionId != sessionId) return null;
      final project = topic != null ? _projectOnly(topic) : updates.any((update) => _projectOnly(update.topic));
      _Scope? resolve(SessionSnapshotEvent target) => _scope(ref, routes, target, selected(), text, project);
      final scope = resolve(baseline);
      if (scope == null) return null;
      final store = ref.read(automaticMemoryStoreProvider);
      final epoch = store.epoch;
      if (!store.allows(epoch)) return null;
      final order = ref.read(_sendOrder);
      bool current() {
        if (!ref.mounted || !store.allows(epoch) || !routes.current()) return false;
        // A turn can start or refresh the same session before its prompt ACK.
        final fresh = snapshot();
        if (fresh == null || fresh.sessionId != sessionId || updates.isEmpty && !identical(fresh, baseline)) {
          return false;
        }
        final proof = ref.read(automaticMemoryRoutesProvider);
        final now = ref.read(aiPersonalizationPrefsProvider);
        return now.loaded &&
            now.crossChatMemoryEnabled &&
            !proof.hasError &&
            !proof.isLoading &&
            identical(proof.value, routes) &&
            resolve(fresh) == scope;
      }

      if (updates.isNotEmpty) {
        return AutomaticMemoryDispatch._(
          settle: order.reserve(scope.key, () async {
            if (!current()) return;
            await store.apply(
              scope: scope.key,
              durable: scope.durable,
              sessionId: sessionId,
              messageId: messageId,
              updates: updates,
              epoch: epoch,
              stillCurrent: current,
            );
          }),
        );
      }
      if (topic == null ||
          !routes.supportsContext ||
          client.carrier.tracer != null ||
          baseline.projections.blank != true) {
        return null;
      }
      final maxBytes = _budget(scope.capacity, baseline.projections, text);
      if (maxBytes <= 0) return null;
      final guard = order.guard(scope.key);
      final sensitiveEpoch = store.sensitiveEpoch;
      bool canRead() =>
          guard.active() &&
          current() &&
          blank() &&
          (!topic.sensitive ||
              sensitiveEpoch == store.sensitiveEpoch &&
                  ref.read(aiPersonalizationPrefsProvider).allowSensitiveMemoryForCloud);
      Future<MemoryHandoff?> read() async {
        final pending = order.pending[scope.key];
        if (pending != null) await pending;
        if (!canRead()) return null;
        final records = await store.read(
          scope: scope.key,
          durable: scope.durable,
          sessionId: sessionId,
          topics: [topic],
          epoch: epoch,
          stillCurrent: canRead,
        );
        if (records.isEmpty || !canRead()) return null;
        final context = selectMemoryContext(
          topic,
          records,
          query: text,
          provider: scope.provider,
          model: scope.model,
          maxBytes: maxBytes,
          allowSensitive: prefs.allowSensitiveMemoryForCloud,
        );
        if (context.isEmpty) return null;
        return () {
          try {
            return canRead() ? context : null;
          } catch (_) {
            return null;
          }
        };
      }

      return AutomaticMemoryDispatch._(
        settle: guard.release,
        recall: () async {
          try {
            return await read().timeout(const Duration(milliseconds: 250));
          } catch (_) {
            guard.release(false);
            return null;
          }
        },
      );
    } catch (_) {
      return null;
    }
  }
}
