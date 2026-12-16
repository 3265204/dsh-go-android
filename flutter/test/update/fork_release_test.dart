import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dsh_app/share_code/conversation_html.dart';
import 'package:dsh_app/state/account/app_info.dart';
import 'package:dsh_app/update/release.dart';
import 'package:dsh_app/update/update_config.dart';
import 'package:flutter/services.dart' show appBuildName, appBuildNumber;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Dart uses the Flutter build version used by Android', () {
    expect(appBuildName, isNotNull);
    expect(AppInfo.version, [appBuildName, ?appBuildNumber].join('+'));
  });

  test('prefer Android fork APKs for this release, not stale or cross-version assets', () {
    const fork = 'dsh-go-android-1.0.1-arm64.apk';
    const legacy = 'dsh-go-1.0.1-arm64.apk';
    for (final names in [
      [fork, legacy, 'dsh-go-android-1.0.0-x64.apk'],
      [legacy, fork],
    ]) {
      final release = parseGithubRelease({
        'tag_name': 'v1.0.1',
        'assets': [
          for (final name in names)
            {'name': name, 'browser_download_url': githubReleaseAsset('v1.0.1', name).toString()},
        ],
      });
      expect(release.apkFor(ApkFlavor.arm64)?.name, fork);
      expect(release.apkFor(ApkFlavor.x64), isNull);
    }
  });

  test('unnamed update manifest assets resolve to the Android release', () {
    final release = parseUpdateManifest({
      'version': '1.0.1',
      'assets': {'arm64': <String, dynamic>{}},
    });
    expect(release.apkFor(ApkFlavor.arm64)?.url, githubReleaseAsset('v1.0.1', 'dsh-go-android-1.0.1-arm64.apk'));
  });

  test('both HTML download actions use the fork without invalidating the inline-script CSP', () {
    final html = conversationHtml('{"text":"</script>__DSHGO_RELEASES__"}', title: '<example>');
    expect(html, contains('data-releases="$githubReleasesPage"'));
    expect(html, contains('&lt;example&gt;'));
    expect(html, contains(r'\u003c/script\u003e__DSHGO_RELEASES__'));
    final script = html.split('<script>').last.split('</script>').first;
    expect('.dataset.releases'.allMatches(script), hasLength(2));
    expect(html, contains("script-src 'sha256-${base64Encode(sha256.convert(utf8.encode(script)).bytes)}'"));
  });
}
