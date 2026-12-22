import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../phone/operator/phone_operator_config.dart' show phoneOperatorUsesOfficialEndpoint;
import '../../runtime/runtime_state.dart';
import '../account/account_state.dart';
import '../session/read_list_epoch.dart';
import '../session/read_list_identity.dart';
import '../settings/ai_personalization_prefs.dart';
import '../settings/settings_state.dart';

const _account = 'deepseek-account';
const _api = 'deepseek-official';
const _platform = 'https://platform.deepseek.com';
const _inference = 'https://api.deepseek.com';
final _memoryRuntime = RegExp(r'^r20-dsh0\.3\.0-rc\.4-node24\.22\.3-ubuntu24\.04\.5-[a-f0-9]{12}$');

/// RC4 publishes no pressure until the first request. Only the shipped models
/// have a known initial window; a smaller deployment limit always wins.
typedef MemoryCapacity = ({int window, int output});

MemoryCapacity? _capacity(Map<String, Object?> settings, String model, {required bool account}) {
  final overrides = settings['modelOverrides'];
  final models = settings['models'];
  Map? entry;
  if (account) {
    if (overrides != null && overrides is! Map) return null;
    final item = overrides is Map ? overrides[model] : null;
    if (item != null && item is! Map) return null;
    entry = item as Map?;
  } else if (models != null) {
    if (models is! List) return null;
    entry = models.whereType<Map>().where((m) => m['id'] == model).singleOrNull;
    if (entry == null) return null;
  }
  final fallback = settings['defaultContextWindow'] ?? 1000000;
  final limit = entry?['contextWindow'] ?? 1048576;
  final output = entry?['maxTokens'] ?? settings['maxTokens'] ?? 256000;
  if (fallback is! int || limit is! int || output is! int || min(limit, fallback) <= 0 || output <= 0) {
    return null;
  }
  return (window: min(1048576, min(limit, fallback)), output: output);
}

/// One local engine plus its checked settings generation. An API key has no
/// stable identity: use an opaque, RAM-only nonce instead of hashing the key.
class MemoryRoutes {
  MemoryRoutes._(this.client, this.current, this.account, this.temporary, this.capacities, this.supportsContext);

  final bool supportsContext;
  final DshClient client;
  final bool Function() current;
  final ReadListIdentity? account;
  final ReadListIdentity? temporary;
  final Map<(String, String), MemoryCapacity> capacities;

  factory MemoryRoutes.verify({
    required DshClient client,
    required bool Function() current,
    required ReadListIdentity? account,
    required bool hasAppKey,
    required String? runtimeVersion,
    required SettingsDescription settings,
    required Map<String, CredentialStatus> credentials,
  }) {
    final namespaces = settings.namespaces;
    final deployment = namespaces[_account]?.value;
    final accountRoute = namespaces['llm-deepseek-account']?.value;
    final apiRoute = namespaces['llm-deepseek']?.value;
    bool official(Map<String, Object?> section) => phoneOperatorUsesOfficialEndpoint(
      section,
      baseEnvironmentAbsent: credentials['DEEPSEEK_BASE_URL']?.configured == false,
    );
    // Cordis may omit static deployment settings from settings/describe.
    // r20 independently enforces the exact destination at HTTP dispatch.
    final signedIn =
        account != null &&
        (deployment == null ||
            deployment['platformOrigin'] == _platform && deployment['inferenceOrigin'] == _inference) &&
        accountRoute != null &&
        official(accountRoute);
    final key = credentials['DEEPSEEK_API_KEY'];
    final keyed =
        hasAppKey &&
        apiRoute != null &&
        key != null &&
        key.configured &&
        key.writable &&
        key.source == 'file' &&
        official(apiRoute);
    ReadListIdentity? temporary;
    if (keyed) {
      final random = Random.secure();
      temporary = ReadListIdentity(base64UrlEncode(List.generate(24, (_) => random.nextInt(256))));
    }
    return MemoryRoutes._(client, current, signedIn ? account : null, temporary, {
      for (final model in ['deepseek-flash', 'deepseek-v4-pro']) ...{
        if (signedIn) (_account, model): ?_capacity(accountRoute, model, account: true),
        if (keyed) (_api, model): ?_capacity(apiRoute, model, account: false),
      },
    }, runtimeVersion != null && _memoryRuntime.hasMatch(runtimeVersion));
  }
}

final _accountIdentity = Provider<ReadListIdentity?>((ref) {
  final connection = ref.watch(readListLiveConnectionProvider);
  if (connection == null || !connection.isLocal) return null;
  final root = ref.watch(localReadListRootProvider);
  final account = ref.watch(accountProvider);
  final id = account.profile?.id;
  if (root.isLoading ||
      root.hasError ||
      (root.value ?? '').isEmpty ||
      !account.connected ||
      !account.signedIn ||
      id == null ||
      id.trim().isEmpty ||
      id.length > 256 ||
      !ref.read(accountProvider.notifier).readListIdentityFor(connection.client) ||
      account.links?.usageUrl != '$_platform/usage' ||
      account.links?.topUpUrl != '$_platform/top_up') {
    return null;
  }
  return ReadListIdentity.of(['automatic-account-v1', root.value, _platform, id]);
});

/// Checks local engine metadata only. Never ask a model to infer credentials
/// or call the catalog just to process a memory.
final automaticMemoryRoutesProvider = FutureProvider<MemoryRoutes?>((ref) async {
  final enabled = ref.watch(aiPersonalizationPrefsProvider.select((p) => p.loaded && p.crossChatMemoryEnabled));
  if (!enabled) return null;
  final connection = ref.watch(readListLiveConnectionProvider);
  if (connection == null ||
      !connection.isLocal ||
      ref.watch(localRuntimeProvider.select((s) => !s.loaded || s.status.inSafeMode))) {
    return null;
  }
  final version = ref.watch(localRuntimeProvider.select((s) => s.status.installedVersion));
  final client = connection.client;
  final generation = client.mux.generation;
  if (generation == null) return null;
  final (loaded, key) = ref.watch(settingsProvider.select((s) => (s.loaded, s.apiKey)));
  if (!loaded) return null;
  final epoch = ref.watch(readListCredentialEpochProvider);
  final account = ref.watch(_accountIdentity);
  if (account == null && key.trim().isEmpty) return null;
  var retired = false;
  bool current() =>
      !retired &&
      ref.mounted &&
      identical(client.mux.generation, generation) &&
      ref.read(readListCredentialEpochProvider) == epoch &&
      ref.read(settingsProvider).apiKey == key &&
      ref.read(_accountIdentity) == account;

  final events = client.hostEvents.listen((event) {
    if (event is CredentialUpdatedEvent ||
        event is HostReadyEvent ||
        event is SettingsUpdatedEvent &&
            const {'llm-deepseek', 'llm-deepseek-account', _account}.contains(event.namespace) ||
        event is UnknownHostEvent &&
            const {'credentials/record-updated', 'llm/adapters-updated'}.contains(event.event)) {
      retired = true;
      if (ref.mounted) ref.invalidateSelf();
    }
  });
  ref.onDispose(() {
    retired = true;
    unawaited(events.cancel());
  });
  try {
    final (settings, credentials) = await (
      client.describeSettings(),
      client.describeCredentials(['DEEPSEEK_API_KEY', 'DEEPSEEK_BASE_URL']),
    ).wait;
    if (!current()) return null;
    return MemoryRoutes.verify(
      client: client,
      current: current,
      account: account,
      hasAppKey: key.trim().isNotEmpty,
      settings: settings,
      credentials: credentials,
      runtimeVersion: version,
    );
  } catch (_) {
    return null;
  }
}, retry: (_, _) => null);
