import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import './connection_state.dart';

/// These capabilities come from the packaged Android runtime and its overlay.
/// Android shell access via the separate phone tool is not a DSH terminal.
const localNodeCapabilities = RuntimeCapabilities(
  platform: 'android',
  shell: RuntimeShellCapabilities(kind: RuntimeShellKind.none, pty: RuntimeSupport.unsupported),
  plugins: RuntimePluginCapabilities(bundled: RuntimeSupport.supported, marketInstall: RuntimeSupport.unsupported),
  python: RuntimeSupport.unsupported,
);

/// Do not offer a terminal while connected to the on-device engine.
final showTerminalProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(activeConnectionProvider.select((c) => c.value?.isLocal == false)),
);

/// Read again whenever the connection changes. Null when there's no answer.
final runtimeCapabilitiesProvider = FutureProvider.autoDispose<RuntimeCapabilities?>((ref) async {
  final connection = ref.watch(activeConnectionProvider).value;
  if (connection?.isLocal == true) return localNodeCapabilities;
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
