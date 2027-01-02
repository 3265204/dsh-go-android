import 'dart:convert';

import 'package:dsh_app/update/checker.dart';
import 'package:dsh_app/update/release.dart';
import 'package:dsh_app/update/update_config.dart';
import 'package:dsh_app/update/update_http.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object> _github(String tag, List<String> assets, {bool draft = false, bool preview = false}) => {
  'tag_name': tag,
  'draft': draft,
  'prerelease': preview,
  'assets': [
    for (final name in assets)
      {'name': name, 'state': 'uploaded', 'browser_download_url': githubReleaseAsset(tag, name).toString()},
  ],
};

class _Http implements UpdateHttp {
  _Http(this.replies, {this.links = const {}});

  final Map<Uri, Object> replies;
  final Map<Uri, String> links;
  final requests = <Uri>[];

  @override
  Future<UpdateHttpResponse> get(
    Uri url, {
    Map<String, String> headers = const {},
    Duration timeout = const Duration(seconds: 15),
  }) async {
    requests.add(url);
    return UpdateHttpResponse(
      status: replies.containsKey(url) ? 200 : 404,
      headers: {if (links[url] case final link?) 'link': link},
      body: Stream.value(utf8.encode(jsonEncode(replies[url]))),
    );
  }

  Future<CheckResult> check({required bool legacy, String? feed, String accelerators = ''}) => UpdateChecker(
    http: this,
    sources: buildUpdateSources(legacy: legacy, mirror: '', feed: feed, accelerators: accelerators),
  ).check();
}

void main() {
  const minnow = 'minnow-1.0.0-arm64.apk';
  const dsh = 'dsh-android-1.1.4-arm64.apk';
  final stable = _github('minnow-v1.0.0', [minnow]);
  final transition = _github('v1.1.4', [dsh]);

  test('a minimal cached manifest uses the compiled package line', () {
    final version = legacyBuild ? '1.1.4' : '1.0.0';
    final release = parseUpdateManifest({
      'version': version,
      'assets': {'arm64': <String, Object>{}},
    });
    final expected = legacyBuild ? githubReleaseAsset('v1.1.4', dsh) : githubReleaseAsset('minnow-v1.0.0', minnow);
    expect(release.apkFor(ApkFlavor.arm64)?.url, expected);
  });

  test('rejects cross-package cached tags and explicit APK URLs', () {
    for (final legacy in [true, false]) {
      final otherTag = legacy ? 'minnow-v1.0.0' : 'v1.1.4';
      final otherUrl = githubReleaseAsset(otherTag, legacy ? minnow : dsh);
      final version = legacy ? '1.0.0' : '1.1.4';
      expect(() => parseUpdateManifest({'version': version, 'tag': otherTag}, legacy: legacy), throwsFormatException);
      expect(
        () => parseUpdateManifest({
          'version': version,
          'assets': {
            'arm64': {'url': otherUrl.toString()},
          },
        }, legacy: legacy),
        throwsFormatException,
      );
    }
  });

  test('both package lines find their own release even when DSH has the higher version', () async {
    final http = _Http({
      githubReleasesApi: [transition, stable],
      githubLatestApi: transition,
    });
    final current = await http.check(legacy: false) as CheckFound;
    expect(current.release.tag, 'minnow-v1.0.0');
    expect(current.release.apkFor(ApkFlavor.arm64)?.name, minnow);
    expect(http.requests, [githubReleasesApi]);
    http.requests.clear();
    final original = await http.check(legacy: true) as CheckFound;
    expect(original.release.tag, 'v1.1.4');
    expect(original.release.apkFor(ApkFlavor.arm64)?.name, dsh);
    expect(http.requests, [githubLatestAsset('update.json'), githubLatestApi]);
  });

  test('the transition APK still uses the Latest manifest without an API call', () async {
    final url = githubLatestAsset('update.json');
    final http = _Http({
      url: {
        'version': '1.1.4+123',
        'assets': {'arm64': <String, Object>{}},
      },
    });
    final update = await http.check(legacy: true) as CheckFound;
    expect(update.release.apkFor(ApkFlavor.arm64)?.url, githubReleaseAsset('v1.1.4', dsh));
    expect(http.requests, [url]);
  });

  test('drafts, previews, other tags and mismatched APKs cannot trigger a Minnow offer', () async {
    final http = _Http({
      githubReleasesApi: [
        transition,
        _github('minnow-v1.0.0', [minnow], draft: true),
        _github('minnow-v1.0.0', [minnow], preview: true),
        _github('minnow-v1.0.0-rc.1', ['minnow-1.0.0-rc.1-arm64.apk']),
        _github('minnow-v1.1.4', [dsh, minnow]),
        _github('v1.0.0', [minnow]),
        _github('minnow-v1.0.0', ['update.json', 'minnow-1.0.0-arm64.apk.tmp']),
      ],
    });
    expect((await http.check(legacy: false) as CheckFailed).failure, CheckFailure.noRelease);
    expect(http.requests, [githubReleasesApi]);
  });

  test('searches all release pages by version, then loads only that tag’s manifest', () async {
    const tag = 'minnow-v1.10.0';
    const apk = 'minnow-1.10.0-x64.apk';
    final page2 = Uri.parse('$githubReleasesApi&page=2');
    final manifest = githubReleaseAsset(tag, 'update.json');
    final http = _Http(
      {
        githubReleasesApi: [
          _github('minnow-v1.9.9', ['minnow-1.9.9-arm64.apk', 'update.json']),
        ],
        page2: [
          _github(tag, [apk, 'update.json']),
          stable,
        ],
        manifest: {
          'version': '1.10.0+99',
          'notesByLocale': {'zh': '更新说明'},
          'assets': {
            'x64': {'sha256': 'a' * 64},
          },
        },
      },
      links: {githubReleasesApi: '<$page2>; rel="next"'},
    );
    final found = await http.check(legacy: false) as CheckFound;
    expect(found.release.version.toString(), '1.10.0+99');
    expect(found.release.notesByLocale['zh'], '更新说明');
    expect(found.release.apkFor(ApkFlavor.x64)?.sha256, 'a' * 64);
    expect(found.release.apkFor(ApkFlavor.x64)?.url, githubReleaseAsset(tag, apk));
    expect(http.requests, [githubReleasesApi, page2, manifest]);
  });

  test('a stale manifest cannot redirect the selected APK to the other release line', () async {
    const tag = 'minnow-v1.0.0';
    final http = _Http({
      githubReleasesApi: [
        _github(tag, [minnow, 'update.json']),
      ],
      githubReleaseAsset(tag, 'update.json'): {
        'tag': 'v1.1.4',
        'version': '1.1.4',
        'assets': {
          'arm64': {'name': dsh},
        },
      },
    });
    final result = await http.check(legacy: false) as CheckFound;
    expect(result.release.apkFor(ApkFlavor.arm64)?.url, githubReleaseAsset(tag, minnow));
    expect(() => parseUpdateManifest(result.release.toManifestJson(), legacy: true), throwsFormatException);
  });

  test('Run does not fall back to either app when its own feed is absent or offline', () async {
    final http = _Http({
      githubReleasesApi: [stable],
      githubLatestApi: transition,
    });
    for (final mirror in ['', 'https://example.org']) {
      final sources = buildUpdateSources(
        appTrack: 'run',
        mirror: mirror,
        accelerators: 'https://proxy.example.org/',
        channelOrigin: 'https://example.org',
        channelToken: 'test',
      );
      final result = await UpdateChecker(http: http, sources: sources).check();
      expect((result as CheckFailed).failure, CheckFailure.noRelease);
      expect(http.requests, [if (mirror.isNotEmpty) Uri.parse('$mirror/run/update.json')]);
    }
  });

  test('an explicit feed is compared with GitHub, a proxy is only a fallback', () async {
    const proxy = 'https://proxy.example.org/';
    final feed = Uri.parse('https://example.org/updates/update.json');
    final http = _Http({
      feed: {
        'version': '1.0.1',
        'assets': {
          'arm64': {'url': 'local.apk'},
        },
      },
      githubReleasesApi: [stable],
    });
    final found = await http.check(legacy: false, feed: feed.toString(), accelerators: proxy) as CheckFound;
    expect(found.release.apkFor(ApkFlavor.arm64)?.url, feed.resolve('local.apk'));
    expect(http.requests, [feed, githubReleasesApi]);
    final mirrored = Uri.parse('$proxy$githubReleasesApi');
    final fallback = _Http({
      mirrored: [stable],
    });
    final result = await fallback.check(legacy: false, accelerators: proxy) as CheckFound;
    expect(result.release.tag, stable['tag_name']);
    expect(fallback.requests, [githubReleasesApi, mirrored]);
  });
}
