import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dsh_app/share_code/conversation_html.dart';
import 'package:dsh_app/state/account/app_info.dart';
import 'package:dsh_app/state/content/artifacts.dart' show FilesChannel, phoneOutputDir;
import 'package:dsh_app/ui/share_code/share_out.dart';
import 'package:dsh_app/update/checker.dart';
import 'package:dsh_app/update/release.dart';
import 'package:dsh_app/update/update_config.dart';
import 'package:dsh_app/update/update_http.dart';
import 'package:flutter/services.dart' show appBuildName, appBuildNumber;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Dart uses the Flutter build version used by Android', () {
    expect(AppInfo.name, 'DSH for Android');
    expect(appBuildName, isNotNull);
    expect(AppInfo.version, [appBuildName, ?appBuildNumber].join('+'));
  });

  test('new exports keep the existing conversation file format', () {
    final share = ShareOut(files: const FilesChannel(), clock: () => DateTime(2026, 12, 31));
    expect(share.fileName(profile: true), 'dsh-android-profile-20261231.dshgo');
    expect(share.fileName(profile: false, name: '@scope/notes'), 'dsh-android-plugin-notes.dshgo');
    expect(phoneOutputDir, '/sdcard/Download/DSH-Android');
  });

  test('the current APK wins over both older names in any order', () {
    const current = 'dsh-android-1.1.2-arm64.apk';
    const previous = 'dsh-go-android-1.1.2-arm64.apk';
    const legacy = 'dsh-go-1.1.2-arm64.apk';
    for (final names in [
      [current, previous, legacy],
      [legacy, current, previous],
      [previous, legacy, current],
    ]) {
      final release = parseGithubRelease({
        'tag_name': 'v1.1.2',
        'assets': [
          for (final name in [...names, 'dsh-android-1.1.1-x64.apk', 'dsh-android-1.1.2-arm64.apk.tmp'])
            {'name': name, 'browser_download_url': githubReleaseAsset('v1.1.2', name).toString()},
        ],
      });
      expect(release.apkFor(ApkFlavor.arm64)?.name, current);
      expect(release.apkFor(ApkFlavor.x64), isNull);
    }
  });

  test('404s and previews with plain tags do not trigger a stable update', () async {
    for (final status in [404, 200]) {
      final http = _PreviewOnly(status);
      final result = await UpdateChecker(
        http: http,
        sources: buildUpdateSources(mirror: ''),
      ).check();
      expect((result as CheckFailed).failure, CheckFailure.noRelease);
      expect(http.requests, [githubLatestAsset('update.json'), githubLatestApi]);
    }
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
      'version': '1.1.2',
      'assets': {'arm64': <String, dynamic>{}},
    });
    expect(release.apkFor(ApkFlavor.arm64)?.url, githubReleaseAsset('v1.1.2', 'dsh-android-1.1.2-arm64.apk'));
  });

  test('both HTML download actions use the fork without invalidating the inline-script CSP', () {
    final html = conversationHtml('{"text":"</script>__DSHGO_RELEASES__"}', title: '<example>');
    expect(html, contains('data-releases="$githubReleasesPage"'));
    expect(html, contains('DSH for Android'));
    expect(html, isNot(contains('DSH Go')));
    expect(html, isNot(contains('dsh-go')));
    expect(html, contains('&lt;example&gt;'));
    expect(html, contains(r'\u003c/script\u003e__DSHGO_RELEASES__'));
    final script = html.split('<script>').last.split('</script>').first;
    expect('.dataset.releases'.allMatches(script), hasLength(2));
    expect(html, contains("script-src 'sha256-${base64Encode(sha256.convert(utf8.encode(script)).bytes)}'"));
  });
}

class _PreviewOnly implements UpdateHttp {
  _PreviewOnly(this.apiStatus);

  final int apiStatus;
  final requests = <Uri>[];

  @override
  Future<UpdateHttpResponse> get(
    Uri url, {
    Map<String, String> headers = const {},
    Duration timeout = const Duration(seconds: 15),
  }) async {
    requests.add(url);
    final status = url == githubLatestApi ? apiStatus : 404;
    final body = status == 200 ? '{"tag_name":"v1.1.2","prerelease":true}' : '';
    return UpdateHttpResponse(status: status, body: Stream.value(utf8.encode(body)));
  }
}
