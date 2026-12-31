import 'package:dsh_app/links/launcher_entries.dart';
import 'package:dsh_app/phone/phone_channel.dart';
import 'package:dsh_app/state/plugins/recognition_filter.dart';
import 'package:dsh_app/update/update_config.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('standard release checks target only the Android fork', () {
    const repo = 'DSH-Android-Community/dsh-android';
    expect(updateRepo, repo);
    final endpoints = defaultUpdateSources().metadataEndpoints();
    expect(endpoints.map((e) => e.url.toString()), [
      'https://github.com/$repo/releases/latest/download/update.json',
      'https://api.github.com/repos/$repo/releases/latest',
    ]);
    expect(endpoints.every((e) => e.headers.isEmpty), isTrue);
    expect(githubReleasesPage.toString(), 'https://github.com/$repo/releases/latest');
  });

  test('the configured mirror recognizes canonical release assets and cached pre-rename links', () {
    const name = 'dsh-go-android-1.1.0-arm64.apk';
    final mirror = UpdateMirror.selfHosted('https://updates.example.org');
    Uri asset(String repo) => Uri.parse('https://github.com/$repo/releases/download/v1.1.0/$name');
    final expected = Uri.parse('https://updates.example.org/download/1.1.0/$name');
    expect(mirror.rewrite(asset('DSH-Android-Community/dsh-android')), expected);
    expect(mirror.rewrite(asset('DSH-Android-Community/dsh-go-android')), expected);
    expect(mirror.rewrite(asset('other/dsh-android')), isNull);
    expect(mirror.rewrite(asset('DSH-Android-Community/other')), isNull);
    expect(mirror.rewrite(githubLatestAsset(name)), isNull);
  });

  test('update proxies are opt-in for both metadata and downloads', () {
    final apk = githubReleaseAsset('v1.0.1', 'app.apk');
    final direct = buildUpdateSources(mirror: '');
    expect(direct.metadataEndpoints().any((e) => e.isAccelerator), isFalse);
    expect(direct.downloadUrls([apk]).single.url, apk);

    const proxy = 'https://proxy.example.org/';
    final custom = buildUpdateSources(mirror: '', accelerators: ' , $proxy , ');
    expect(custom.metadataEndpoints().where((e) => e.isAccelerator).single.url.host, 'proxy.example.org');
    expect(custom.downloadUrls([apk]).map((e) => e.url), [apk, Uri.parse('$proxy$apk')]);
  });

  test('run builds stay on their own feed', () {
    final sources = buildUpdateSources(mirror: 'https://example.org/', updateChannel: 'run');
    expect(sources.metadataEndpoints().single.url.toString(), 'https://example.org/run/update.json');
    expect(buildUpdateSources(mirror: '', updateChannel: 'run').metadataEndpoints(), isEmpty);
  });

  test('voice shortcut is no longer consumed; regular text works', () {
    expect(LauncherEntry.parse({'kind': 'voice'}), isNull);
    final entry = LauncherEntry.parse({'kind': 'new', 'text': '你好'}) as NewChatEntry;
    expect(entry.text, '你好');
  });

  test('recognition entries are hidden, unrelated audio and TTS are not', () {
    for (final id in [
      'ui-voice-input',
      'include:ui-voice-input',
      'speech-to-text',
      'include:api-speech-to-text',
      '@deepseek-ai/dsh-experimental-voice-input-bundle',
      '@deepseek-ai/dsh-experimental-client-ui-voice-input',
      '@deepseek-ai/dsh-experimental-speech-to-text-sensevoice/lib',
      '@deepseek-ai/dsh-speech-to-text-deepseek',
      'dsh-voice-scribe',
    ]) {
      expect(isRecognitionPlugin(id), isTrue, reason: id);
    }
    expect(isRecognitionPlugin('@deepseek-ai/dsh-text-to-speech-deepseek'), isFalse);
    expect(isRecognitionPlugin('dsh-media'), isFalse);
    expect(isRecognitionPlugin('voice-activity-detection'), isFalse);
  });

  testWidgets('pause is opt-in, old allow flags and unrelated policy writes cannot opt in', (tester) async {
    expect(PhonePolicies.fromMap({'allowLocked': true}).pauseBackgroundOnScreenOff, isFalse);
    final policies = PhonePolicies.fromMap({'pauseBackgroundOnScreenOff': true});
    expect(policies.pauseBackgroundOnScreenOff, isTrue);
    const methods = MethodChannel('test/fork-phone');
    final channel = PhoneChannel(methods: methods);
    final writes = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(methods, (call) async {
      expect(call.method, 'setPolicies');
      writes.add(call.arguments);
      return true;
    });
    await channel.setAppRules(policies);
    expect(writes, [
      {'denyPackages': [], 'confirmEveryWritePackages': []},
    ]);
    for (final payload in writes) {
      expect(payload, isNot(contains('pauseBackgroundOnScreenOff')));
      expect(payload, isNot(contains('allowLocked')));
      expect(payload, isNot(contains('alwaysAllowEnabled')));
    }
  });
}
