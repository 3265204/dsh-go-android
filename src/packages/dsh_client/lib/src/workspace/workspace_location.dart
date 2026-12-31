import '../core/errors.dart';
import '../core/host_protocol.dart';
import '../core/json.dart';
import '../session/session_api.dart';

final _absolute = RegExp(r'^(?:/|[A-Za-z]:[\\/]|\\\\)');

/// The new file service requires the current execution host even for an absolute
/// path. Resolve it for each operation, since a session can move between hosts.
extension WorkspaceAddress on DshClient {
  Future<JsonMap> workspaceAddress(String sessionId, String path) async {
    final generation = mux.generation;
    final scope = {'workspaceFileScopeId': sessionId};
    final modern = await hostAtLeast('0.4.0-alpha.2');
    final state = modern ? await projections(sessionId) : null;
    if (generation != null && !identical(generation, mux.generation)) {
      throw const DshCarrierLostException('workspace link changed');
    }
    if (!modern) return {...scope, 'path': path.isEmpty ? '.' : path};
    if (state == null) throw const DshRemoteException('session/not-found', 'Unknown file session');
    final remote = state.values['workingDirectoryHost'];
    final host = asMap(remote);
    final hostId = asString(host?['id']);
    final root = asString(remote == null ? state.values['workingDirectory'] : host?['cwd']);
    if (!state.has('workingDirectoryHost') || (remote != null && (hostId == null || hostId.isEmpty))) {
      throw const DshRemoteException('workspace-file/host-unavailable', 'Missing execution host');
    }
    var target = path;
    if (!_absolute.hasMatch(path)) {
      if (root == null || !_absolute.hasMatch(root)) {
        throw const DshRemoteException('workspace-file/host-unavailable', 'Missing absolute workspace directory');
      }
      final separator = root.contains(r'\') && !root.contains('/') ? r'\' : '/';
      target = path.isEmpty || path == '.' ? root : (root.endsWith(separator) ? root : root + separator) + path;
    }
    return {
      ...scope,
      'location': {'path': target, 'hostId': ?hostId},
    };
  }
}
