import 'package:dsh_app/runtime/local_paths.dart';
import 'package:dsh_app/state/content/artifacts.dart';
import 'package:dsh_app/state/engine/connection_state.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:dsh_app/ui/workspace/directory_picker.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Files extends FilesChannel {
  int scans = 0;

  @override
  Future<List<PhoneOutput>> listOutputs({int depth = 3}) async {
    scans++;
    return const [];
  }
}

void main() {
  test('the Android native directory picker offers the physical home and workspace', () {
    LocalPaths.debugRoot = '/sandbox';
    addTearDown(() => LocalPaths.debugRoot = null);
    final places = directoryShortcuts(local: true, phoneStorage: false);
    expect(places.map((place) => place.path), ['/sandbox/root/workspace', '/sandbox/root']);
  });

  for (final (local, storage, enabled) in [
    (true, false, false),
    (true, true, true),
    (false, true, false),
  ]) {
    test('Android native output scans, local=$local, phoneStorage=$storage', () async {
      LocalPaths.debugRoot = '/sandbox';
      addTearDown(() => LocalPaths.debugRoot = null);
      final files = _Files();
      final client = DshClient(DshConnection(Uri.parse('http://127.0.0.1')));
      addTearDown(client.close);
      final container = ProviderContainer.test(overrides: [
        activeConnectionProvider.overrideWithValue(AsyncData(HostConnection(client: client, isLocal: local))),
        settingsProvider.overrideWithBuild((ref, _) => AppSettings(phoneStorage: storage)),
        filesChannelProvider.overrideWithValue(files),
      ]);

      container.read(phoneOutputsProvider);
      expect(files.scans, enabled ? 1 : 0);
      await container.read(phoneOutputsProvider.notifier).refresh();
      expect(files.scans, enabled ? 2 : 0);
    });
  }
}
