import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../runtime/runtime_state.dart';
import './connection_state.dart';

/// Safe mode starts without local command or package management tools.
final localSafeModeProvider = Provider<bool>(
  (ref) => ref.watch(localRuntimeProvider.select((s) => s.status.inSafeMode)),
);

const safeNodeCapabilities = RuntimeCapabilities(
  platform: 'android',
  shell: RuntimeShellCapabilities(kind: RuntimeShellKind.none, pty: RuntimeSupport.unsupported),
  plugins: RuntimePluginCapabilities(bundled: RuntimeSupport.unsupported, marketInstall: RuntimeSupport.unsupported),
  python: RuntimeSupport.unsupported,
);

const localNodeCapabilities = RuntimeCapabilities(
  platform: 'android',
  shell: RuntimeShellCapabilities(kind: RuntimeShellKind.system, pty: RuntimeSupport.supported),
  plugins: RuntimePluginCapabilities(bundled: RuntimeSupport.supported, marketInstall: RuntimeSupport.unsupported),
  python: RuntimeSupport.supported,
  nodeScripts: RuntimeNodeScripts.process,
  processSpawn: RuntimeSupport.supported,
);

/// Keep the remote Host's own transport restrictions.
final showTerminalProvider = Provider.autoDispose<bool>((ref) {
  final local = ref.watch(activeConnectionProvider.select((c) => c.value?.isLocal));
  return local != null && (!local || !ref.watch(localSafeModeProvider));
});

/// Read again whenever the connection changes. Null when there's no answer.
final runtimeCapabilitiesProvider = FutureProvider.autoDispose<RuntimeCapabilities?>((ref) async {
  final connection = ref.watch(activeConnectionProvider).value;
  if (connection?.isLocal == true) {
    return ref.watch(localSafeModeProvider) ? safeNodeCapabilities : localNodeCapabilities;
  }
  final client = connection?.client;
  if (client == null || !client.canReadRuntimeCapabilities) return null;
  try {
    return await client.readRuntimeCapabilities();
  } on Object {
    return null;
  }
});

/// The engine said it refuses market installs, so don't offer one to fail.
final marketInstallRefusedProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(runtimeCapabilitiesProvider).value?.plugins.marketInstall == RuntimeSupport.unsupported,
);
