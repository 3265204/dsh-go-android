import 'package:dsh_app/diagnostics/diagnostics_channel.dart';
import 'package:dsh_app/runtime/local_footprint.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Diagnostics extends DiagnosticsChannel {
  const _Diagnostics(this.free, this.manifest);

  final int free;
  final Map<String, Object?> manifest;

  @override
  Future<NativeDiagnostics> info() async =>
      NativeDiagnostics(device: {'freeStorageMb': free}, manifest: manifest);
}

void main() {
  Future<LocalFootprint> read(int free, Map<String, Object?> manifest) {
    final container = ProviderContainer(
      overrides: [
        diagnosticsChannelProvider.overrideWithValue(
          _Diagnostics(free, manifest),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container.read(localFootprintProvider.future);
  }

  test(
    'uses the installer estimate and rounds the reserve only once',
    () async {
      const mib = 1024 * 1024;
      const sizes = {
        'uncompressedBytes': 70 * mib,
        'installBytes': 160 * mib + 1,
        'requiredInstallBytes': 184 * mib + 1,
      };
      final low = await read(184, sizes);
      expect(low.unpackedMb, 160);
      expect(low.requiredStorageMb, 185);
      expect(low.requiredRoundedMb, 200);
      expect(low.lowStorage, isTrue);
      expect((await read(185, sizes)).lowStorage, isFalse);
    },
  );

  test('absent or malformed estimates never invent a disk warning', () async {
    final missing = await read(0, {
      'installBytes': -1,
      'requiredInstallBytes': 'incorrect',
    });
    expect(missing.unpackedMb, isNull);
    expect(missing.lowStorage, isFalse);
    final old = await read(110, {'uncompressedBytes': 100 * 1024 * 1024});
    expect(old.requiredStorageMb, 115);
    expect(old.lowStorage, isTrue);
  });
}
