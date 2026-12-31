import '../plugins/plugins_api.dart' show compareSemver;
import '../runtime/client_inventory_api.dart' show parseWebBootGraph;
import '../session/session_api.dart';
import 'carrier.dart';

final _versions = Expando<Future<String?>>('hostProtocolVersion');

/// Read the version from the authenticated host. Never reuse it across reconnects.
extension HostProtocol on DshClient {
  Future<bool> hostAtLeast(String release) async {
    final link = mux.generation;
    final version = link == null ? await _readVersion() : await (_versions[link] ??= _readVersion());
    if (version == null && link != null) _versions[link] = null;
    return version != null && compareSemver(version, release) >= 0;
  }

  Future<String?> _readVersion() async {
    final transport = carrier;
    if (transport is! DshHttpCarrier) return transport.hostVersion;
    try {
      final response = await transport.connection.getBounded(
        '/',
        maxBytes: 4 * 1024 * 1024,
        autoUncompress: true,
        timeout: const Duration(seconds: 1),
      );
      return response.statusCode == 200 ? parseWebBootGraph(response.text)?.release?.version : null;
    } on Object {
      // A missing boot page is common on older hosts and headless transports.
      return null;
    }
  }
}
