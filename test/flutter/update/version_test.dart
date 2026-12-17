import 'package:dsh_app/update/version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('display version r1.0 parses as semver 1.0.0', () {
    final version = AppVersion.tryParse('r1.0');
    expect(version, isNotNull);
    expect(version!.name, '1.0.0');
    expect(version.displayName, 'r1.0');
    expect(version.build, isNull);
  });

  test('r-prefixed version keeps the build number and compares numerically', () {
    final version = AppVersion.tryParse('r1.0+7')!;
    expect(version.name, '1.0.0');
    expect(version.displayName, 'r1.0');
    expect(version.build, 7);
    expect(version.isNewerThan(AppVersion.tryParse('0.9.2+9')!), isTrue);
    expect(AppVersion.tryParse('v1.0')!.compareTo(AppVersion.tryParse('1.0.0')!), 0);
  });
}
