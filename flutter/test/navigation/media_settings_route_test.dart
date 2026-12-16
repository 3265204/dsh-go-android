import 'package:dsh_app/ui/app_navigation.dart';
import 'package:dsh_app/ui/settings/media_settings_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the media failure action still resolves to native media settings', () {
    expect(pageForId('media', null), isA<MediaSettingsPage>());
  });
}
