import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../diagnostics/diagnostics_channel.dart';
import './runtime_bridge.dart';

// What the on-device runtime costs, shown where the
// person decides whether to install it (first run, 安装本机运行环境).

extension RuntimeMissing on RuntimeStatus {
  /// Android reported no runtime on this phone: never installed, or
  /// uninstalled. Every real report names the bundled runtime; a status
  /// without one is no report at all (no native side: tests, other
  /// platforms) and counts as unknown, not missing.
  bool get runtimeMissing => phase == RuntimePhase.notInstalled && bundledVersion != null;
}

/// The phone's memory and free storage, and the bundled runtime's unpacked
/// size; any of them null when Android did not say.
class LocalFootprint {
  const LocalFootprint({this.totalMemoryMb, this.freeStorageMb, this.unpackedMb, this.installReserveMb});

  /// `ActivityManager.MemoryInfo.totalMem`, MiB.
  final int? totalMemoryMb;

  /// Free space where the runtime unpacks (app files dir), MiB.
  final int? freeStorageMb;

  /// Approximate installed size in MiB, including filesystem allocation when known.
  final int? unpackedMb;

  /// The installer’s own space check, rounded up to the next MiB.
  final int? installReserveMb;

  /// Below this the remote host is the suggested way. Phones report less
  /// than their rated memory: a 4 GB phone reads about 3.7 GB, a 6 GB one
  /// about 5.5 GB.
  static const lowMemoryMb = 5 * 1024;

  /// Approximate engine memory. Additional tool processes can increase it.
  static const engineMemoryMb = 300;

  int? get requiredStorageMb => installReserveMb ?? (unpackedMb == null ? null : (unpackedMb! * 115 + 99) ~/ 100);

  /// [requiredStorageMb] rounded up to 50, for the 「存储空间不足」 line.
  int? get requiredRoundedMb => requiredStorageMb == null ? null : (requiredStorageMb! + 49) ~/ 50 * 50;

  bool get lowMemory => totalMemoryMb != null && totalMemoryMb! < lowMemoryMb;

  bool get lowStorage => freeStorageMb != null && requiredStorageMb != null && freeStorageMb! < requiredStorageMb!;

  /// Point to the remote host first: this phone is short of memory or room.
  bool get suggestRemote => lowMemory || lowStorage;

  /// A size as people read it: to the nearest 50 MB.
  static int round(int mb) => ((mb + 25) ~/ 50) * 50;
}

/// Read once per launch from the diagnostics channel (no native side in
/// tests or off Android: every figure null).
final localFootprintProvider = FutureProvider<LocalFootprint>((ref) async {
  final info = await ref.watch(diagnosticsChannelProvider).info();
  int? whole(Object? v) => v is num && v >= 0 ? v.round() : null;
  const mib = 1024 * 1024;
  int? size(String key) {
    final bytes = info.manifest[key];
    return bytes is int && bytes > 0 ? bytes : null;
  }

  final installed = size('installBytes') ?? size('uncompressedBytes');
  final required = size('requiredInstallBytes');
  final memory = whole(info.device['memoryMb']);
  return LocalFootprint(
    totalMemoryMb: memory == 0 ? null : memory,
    freeStorageMb: whole(info.device['freeStorageMb']),
    unpackedMb: installed == null ? null : (installed / mib).round(),
    installReserveMb: required == null ? null : (required + mib - 1) ~/ mib,
  );
});
