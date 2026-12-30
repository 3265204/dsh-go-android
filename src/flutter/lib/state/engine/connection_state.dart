import 'dart:async';

import 'package:dsh_client/dsh_client.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../runtime/runtime_bridge.dart';
import '../../runtime/container_paths.dart';
import '../content/workspaces_state.dart';
import '../../runtime/runtime_state.dart';
import './hosts_state.dart';
import '../plugins/permission_default_repair.dart';
import '../plugins/provider_backend.dart';
import '../plugins/provider_keys.dart';
import '../settings/settings_state.dart';
import '../../ui/common/status_dot.dart' show StatusTone;

/// Resume wakes the local connection even when network connectivity never changed.
final networkKicksProvider = Provider<Stream<void>>((ref) {
  final kicks = StreamController<void>.broadcast();
  final lifecycle = AppLifecycleListener(onResume: () => kicks.add(null));
  ref.onDispose(() {
    lifecycle.dispose();
    unawaited(kicks.close());
  });
  return kicks.stream;
});

/// A connected DSH host: the on-device engine, an SSH host or a relay device.
class HostConnection {
  const HostConnection({
    required this.client,
    this._label,
    required this.isLocal,
    this.kind = HostKind.local,
    this.hostId,
    this.name,
    this.workingDirectory,
  });

  final DshClient client;

  /// A fixed label (tests); null builds it from [kind] and [name].
  final String? _label;

  /// The host's own name (SSH / relay); null for 本机 or when not known.
  final String? name;

  /// Shown in the chat header: "本机", "电脑，SSH", "家里的 Mac，远程".
  /// Built on read, so it follows a language switch on a live connection.
  String get label => _label ?? hostLabel(kind, name);
  final bool isLocal;
  final HostKind kind;
  final String? hostId;

  /// Default cwd for new sessions on a remote host (absolute, `~` resolved);
  /// null lets the remote DSH pick.
  final String? workingDirectory;
}

typedef LocalClientConnector = Future<DshClient> Function({required Uri baseUri, required String token});

/// [DshClient.connect]; tests swap it to decide when a connect finishes.
final localClientConnectorProvider = Provider<LocalClientConnector>(
  (ref) =>
      ({required baseUri, required token}) =>
          DshClient.connect(baseUri: baseUri, token: token, backgroundLists: true, startMux: false),
);

/// Connects to the local `dsh web` once the native runtime reports it running.
class LocalConnectionController extends AsyncNotifier<HostConnection?> {
  @override
  Future<HostConnection?> build() async {
    // This build's ref: `ref` always points at the newest build, so only
    // `r.mounted` tells that a token change superseded this one.
    final r = ref;
    // Riverpod retains the previous value through loading and errors. The
    // prior build has already closed that client, even during a token change.
    if (state.value != null) {
      state = const AsyncData(null);
      state = const AsyncLoading();
    }
    // Riverpod retains a retrying error even while the next login is in flight.
    // Only wake the retry if this particular attempt has already failed.
    var failed = false;
    final kicks = r.watch(networkKicksProvider).listen((_) {
      if (!r.mounted) return;
      if (failed) {
        r.invalidateSelf();
      } else {
        state.value?.client.mux.retryIfWaiting();
      }
    });
    r.onDispose(() => unawaited(kicks.cancel()));
    try {
      return await _connect(r);
    } catch (_) {
      failed = true;
      rethrow;
    }
  }

  Future<HostConnection?> _connect(Ref r) async {
    final endpoint = r.watch(
      localRuntimeProvider.select((s) {
        final st = s.status;
        return st.phase == RuntimePhase.running ? (st.baseUrl, st.token) : (null, null);
      }),
    );
    final (baseUrl, token) = endpoint;
    if (baseUrl == null || token == null) return null;

    if (ContainerPaths.enabled) {
      final paths = await ContainerPaths.refresh();
      if (!r.mounted) return null;
      if (r.read(activeHostProvider).isLocal) {
        await r.read(workspacePrefsProvider.notifier).relocate(paths);
      }
      if (!r.mounted) return null;
    }

    final client = await r.read(localClientConnectorProvider)(baseUri: Uri.parse(baseUrl), token: token);
    if (!r.mounted) {
      await client.close();
      return null;
    }
    r.onDispose(() => unawaited(client.close()));
    (Object, StackTrace)? readyFailure;
    final ready = client.mux.ready(timeout: const Duration(seconds: 20));
    unawaited(
      ready.then<void>(
        (_) {},
        onError: (Object error, StackTrace stack) {
          readyFailure = (error, stack);
          // Error/retry states retain their previous value. Retire our published
          // connection before closing it, without changing an unpublished build.
          if (r.mounted && identical(state.value?.client, client)) {
            state = const AsyncData(null);
          }
          unawaited(client.close());
        },
      ),
    );

    // Keep DSH's own credential store in sync with the key saved in the app.
    r.listen(settingsProvider.select((s) => s.apiKey), (prev, next) {
      if (next == prev) return;
      if (next.isNotEmpty) {
        unawaited(_pushKey(client, next));
      } else if (prev != null && prev.isNotEmpty) {
        unawaited(client.clearProviderKey().catchError((_) {}));
      }
    });
    final apiKey = r.read(settingsProvider).apiKey;
    if (apiKey.isNotEmpty) await _pushKey(client, apiKey);
    if (!r.mounted) return null;
    if (readyFailure case final failure?) Error.throwWithStackTrace(failure.$1, failure.$2);
    final connection = HostConnection(client: client, isLocal: true);
    // HTTP is usable now; keep build pending so ready failures retain Riverpod's retry policy.
    state = AsyncData(connection);
    await ready;
    if (!r.mounted) return null;
    // Custom providers' keys kept on the phone go back in where the engine
    // lost them; never awaited (the catalog refreshes when they land).
    unawaited(
      healProviderKeys(
        ClientProviderBackend(client, isLocal: true, hostLabel: appL10n.commonThisPhone),
        r.read(providerKeyVaultProvider),
      ).catchError((_) => const <String>[]),
    );
    // An Auto default an older app saved keeps DSH's permission presets from
    // starting; it comes out once, with a restart.
    unawaited(clearAutoDefaultPreset(r.container));

    return connection;
  }

  Future<void> _pushKey(DshClient client, String key) async {
    try {
      await client.setProviderKey(key);
    } catch (_) {
      // Rejected when the launch environment already provides the key; harmless.
    }
  }
}

final localConnectionProvider = AsyncNotifierProvider<LocalConnectionController, HostConnection?>(
  LocalConnectionController.new,
);

final activeConnectionProvider = Provider<AsyncValue<HostConnection?>>((ref) => ref.watch(localConnectionProvider));

final hostNameProvider = Provider.autoDispose.family<String?, HostRef>((ref, host) => null);

class _RemoteConnectionController extends AsyncNotifier<HostConnection?> {
  @override
  Future<HostConnection?> build() async => null;
  void retry() {}
}

final remoteConnectionProvider = AsyncNotifierProvider.autoDispose
    .family<_RemoteConnectionController, HostConnection?, HostRef>((_) => _RemoteConnectionController());

final hostLinkStatusProvider = Provider.autoDispose.family<AsyncValue<dynamic>, HostRef>(
  (ref, host) => const AsyncData(null),
);

final hostLinkProvider = Provider.autoDispose.family<dynamic, HostRef>((ref, host) => null);

enum HostLinkPhase { idle, connecting, connected, reconnecting, failed }

class HostLinkError {
  const HostLinkError(this.message, {this.retryable = true});
  final String? message;
  final bool retryable;
}

class HostLinkStep {
  const HostLinkStep(this.label);
  final String label;
}

class HostLinkStatus {
  const HostLinkStatus({
    this.phase = HostLinkPhase.idle,
    this.error,
    this.step,
    this.tone = StatusTone.ok,
    this.label = '',
  });
  static const idle = HostLinkStatus();
  final HostLinkPhase phase;
  final HostLinkError? error;
  final HostLinkStep? step;
  final StatusTone tone;
  final String label;
}

dynamic watchHostStatus(dynamic ref, HostRef host, {bool showRelayPath = false}) =>
    (label: appL10n.commonThisPhone, tone: StatusTone.ok);
