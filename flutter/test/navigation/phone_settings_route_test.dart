import 'package:dsh_app/ui/app_navigation.dart';
import 'package:dsh_app/ui/phone/phone_control_screen.dart';
import 'package:dsh_app/ui/settings/index/spot_anchor.dart';
import 'package:dsh_app/ui/settings/index/spots.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the permission route opens phone controls focused at the confirmation row', () {
    final spot = Spots.phoneConfirm;
    final destination = pageForId(spot.link!, null) as SpotFocus;
    expect(destination.target, spot.id);
    expect(destination.child, isA<PhoneControlScreen>());
  });
}
