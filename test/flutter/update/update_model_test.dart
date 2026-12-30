import 'package:flutter_test/flutter_test.dart';

import 'package:dsh_app/state/account/update_model.dart';
import 'package:dsh_app/update/release.dart';
import 'package:dsh_app/update/version.dart';

void main() {
  test('automatic checks respect both success and failure cooldowns', () {
    final now = DateTime.utc(2026, 12, 16, 12);
    expect(isAutoCheckDue(now: now), isTrue);
    expect(isAutoCheckDue(now: now, lastChecked: now.subtract(const Duration(hours: 23))), isFalse);
    expect(isAutoCheckDue(now: now, lastAttempt: now.subtract(const Duration(hours: 3))), isFalse);
    expect(
      isAutoCheckDue(
        now: now,
        lastChecked: now.subtract(const Duration(hours: 24)),
        lastAttempt: now.subtract(const Duration(hours: 4)),
      ),
      isTrue,
    );
    expect(isAutoCheckDue(now: now, lastAttempt: now.add(const Duration(minutes: 1))), isTrue);
  });

  test('the update model offers the matching patch until it fails', () {
    final current = AppVersion.tryParse('1.0.0')!;
    final latest = AppVersion.tryParse('1.1.0+12')!;
    final asset = ReleaseAsset(name: 'update.apk', url: Uri.https('example.com', 'update.apk'), size: 100);
    const patch = ReleasePatch(from: 'installed', name: 'update.patch', size: 20, sha256: 'patch');
    final state = AppUpdateState(
      current: current,
      flavor: ApkFlavor.arm64,
      latest: ReleaseInfo(
        version: latest,
        tag: 'v1.1.0',
        apks: {ApkFlavor.arm64: asset},
        patches: const {
          ApkFlavor.arm64: [patch],
        },
      ),
      installedSha256: 'installed',
      skippedVersion: '1.1.0',
    );
    expect(state.isSkipped, isTrue);
    expect(state.patch, same(patch));
    expect(state.downloadSize, 20);
    expect(state.copyWith(patchFailedVersion: () => latest.toString()).downloadSize, 100);
    expect(state.copyWith(flavor: ApkFlavor.x64).downloadSize, isNull);
    expect(state.copyWith(latest: () => null).hasUpdate, isFalse);
  });
}
