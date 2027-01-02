import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/state/settings/assistant_voice_model.dart';
import 'package:dsh_app/ui/onboarding/ai_personalization_step.dart';
import 'package:dsh_app/ui/settings/ai_personalization_section.dart';
import 'package:dsh_app/ui/settings/settings_widgets.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_app/update/downloader.dart';
import 'package:dsh_app/update/update_http.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _bytes = {
  'model.int8.onnx': [1, 2, 3, 4],
  'tokens.txt': [5, 6],
};

class _Source implements UpdateHttp {
  final requests = <(String, String?)>[];
  bool corrupt = false;
  final requested = Completer<void>();
  Completer<void>? wait;

  @override
  Future<UpdateHttpResponse> get(
    Uri url, {
    Map<String, String> headers = const {},
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final name = url.pathSegments.last;
    final range = headers['range'];
    requests.add((name, range));
    if (!requested.isCompleted) requested.complete();
    await wait?.future;
    final offset = range == null ? 0 : int.parse(range.substring(6, range.length - 1));
    final bytes = corrupt && name == 'tokens.txt' ? [9, 9] : _bytes[name]!;
    return UpdateHttpResponse(
      status: offset == 0 ? 200 : 206,
      headers: {if (offset != 0) 'content-range': 'bytes $offset-${bytes.length - 1}/${bytes.length}'},
      body: Stream.value(bytes.sublist(offset)),
    );
  }
}

class _RejectedPreference extends Fake implements SharedPreferences {
  bool cached = false;

  @override
  Future<bool> setBool(String key, bool value) async {
    cached = value;
    return false;
  }

  @override
  Future<void> reload() async => cached = false;

  @override
  Object? get(String key) => cached;
}

class _VoiceModel extends AssistantVoiceModel {
  int downloads = 0;
  int removals = 0;

  @override
  Future<VoiceModelStatus> build() async => const VoiceModelStatus(VoiceModelPhase.missing);

  @override
  Future<void> download() async {
    downloads++;
    state = AsyncData(VoiceModelStatus(VoiceModelPhase.downloading, received: total ~/ 2));
  }

  @override
  void cancel() {
    state = AsyncData(VoiceModelStatus(VoiceModelPhase.paused, received: total ~/ 2));
  }

  void finish() {
    state = AsyncData(VoiceModelStatus(VoiceModelPhase.ready, received: total, voiceMode: true));
  }

  @override
  Future<void> remove() async {
    removals++;
    state = const AsyncData(VoiceModelStatus(VoiceModelPhase.missing));
  }
}

void main() {
  group('SenseVoice files', () {
    const mode = 'assistant_voice_mode';
    late SharedPreferences prefs;
    late Directory dir;
    late _Source http;
    late ProviderContainer container;
    File file(String name) => File('${dir.path}/$name');
    VoiceModelStatus status() => container.read(assistantVoiceModelProvider).requireValue;
    AssistantVoiceModel controller() => container.read(assistantVoiceModelProvider.notifier);

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      dir = await Directory.systemTemp.createTemp('dsh-assistant-voice-');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });
      http = _Source();
      container = ProviderContainer(
        overrides: [
          assistantVoiceModelProvider.overrideWith(
            () => AssistantVoiceModel(
              directory: () async => dir,
              preferences: () async => prefs,
              http: http,
              files: [
                for (final entry in _bytes.entries)
                  (
                    name: entry.key,
                    size: entry.value.length,
                    sha256: sha256.convert(entry.value).toString(),
                    urls: ['https://example.invalid/${entry.key}'],
                  ),
              ],
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
    });

    test('only a verified pair is ready and retry reuses the valid file', () async {
      http.corrupt = true;
      await container.read(assistantVoiceModelProvider.future);
      expect(status().phase, VoiceModelPhase.missing);
      expect(http.requests, isEmpty);
      await controller().download();
      expect(status().failure, DownloadFailure.checksum);
      expect(prefs.get(mode), isNull);
      expect(await file('ready').exists(), isFalse);
      expect(await file('tokens.txt').exists(), isFalse);

      http.corrupt = false;
      await controller().download();
      expect(http.requests.map((r) => r.$1), ['model.int8.onnx', 'tokens.txt', 'tokens.txt']);
      expect(status().phase, VoiceModelPhase.ready);
      expect(status().received, 6);
      expect(status().voiceMode, isTrue);
      expect(prefs.getBool(mode), isTrue);
      expect(await file('ready').exists(), isTrue);
      await controller().remove();
      expect(status().phase, VoiceModelPhase.missing);
      expect(prefs.getBool(mode), isFalse);
      expect(await dir.exists(), isFalse);
    });

    test('existing files stay manual until opted in, and switching back retains the model', () async {
      for (final entry in _bytes.entries) {
        await file(entry.key).writeAsBytes(entry.value);
      }
      await file('ready').create();
      await container.read(assistantVoiceModelProvider.future);
      expect(status().phase, VoiceModelPhase.ready);
      expect(status().voiceMode, isFalse);
      expect(prefs.get(mode), isNull);
      await controller().setVoiceMode(true);
      expect(prefs.getBool(mode), isTrue);
      container.invalidate(assistantVoiceModelProvider);
      await container.read(assistantVoiceModelProvider.future);
      expect(status().voiceMode, isTrue);
      await controller().setVoiceMode(false);
      expect(status().voiceMode, isFalse);
      expect(prefs.getBool(mode), isFalse);
      expect(await file('ready').exists(), isTrue);
      expect(http.requests, isEmpty);
    });

    test('failed preference write keeps a verified model and never reports automatic input as enabled', () async {
      prefs = _RejectedPreference();
      await container.read(assistantVoiceModelProvider.future);
      await controller().download();
      expect(status().phase, VoiceModelPhase.ready);
      expect(status().voiceMode, isFalse);
      expect(status().modeFailed, isTrue);
      expect(prefs.get(mode), isFalse);
      expect(await file('ready').exists(), isTrue);
    });

    test('an interrupted download resumes only on request and can be cancelled without losing its prefix', () async {
      await file('model.int8.onnx.part').writeAsBytes([1, 2]);
      await file('ready').create();
      await container.read(assistantVoiceModelProvider.future);
      expect(await file('ready').exists(), isFalse);
      expect(status().phase, VoiceModelPhase.paused);
      expect(status().received, 2);
      expect(http.requests, isEmpty);
      http.wait = Completer<void>();
      final pending = controller().download();
      await http.requested.future;
      await controller().download();
      await controller().remove();
      controller().cancel();
      expect(status().phase, VoiceModelPhase.cancelling);
      http.wait!.complete();
      await pending;
      expect(status().phase, VoiceModelPhase.paused);
      expect(await file('model.int8.onnx.part').readAsBytes(), [1, 2]);
      expect(http.requests.single, ('model.int8.onnx', 'bytes=2-'));
      expect(prefs.get(mode), isNull);
      await controller().download();
      expect(http.requests[1], ('model.int8.onnx', 'bytes=2-'));
      expect(status().phase, VoiceModelPhase.ready);
      expect(prefs.getBool(mode), isTrue);
    });
  });

  testWidgets('voice download is optional, continues into settings and can be resumed or deleted', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final model = _VoiceModel();
    final container = ProviderContainer(overrides: [assistantVoiceModelProvider.overrideWith(() => model)]);
    addTearDown(container.dispose);
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Future<void> show(Widget page) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(theme: buildLightTheme(), home: page),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tap(String label) async {
      final button = find.text(label).last;
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    var continued = false;
    await show(AiPersonalizationStep(onDone: () => continued = true));
    expect(model.downloads, 0);
    expect(find.textContaining(appL10n.assistantVoiceModeHint), findsOneWidget);
    expect(find.byKey(SpotKey(Spots.assistantVoice.id)), findsNothing);
    await tap(appL10n.assistantVoiceModelDownload((model.total / 1000000).ceil()));
    expect(model.downloads, 1);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tap(appL10n.commonContinue);
    expect(continued, isTrue);

    await show(const Scaffold(body: SingleChildScrollView(child: AiPersonalizationSection())));
    expect(find.byKey(SpotKey(Spots.assistantVoice.id)), findsOneWidget);
    await tap(appL10n.updateCancelDownload);
    expect(find.textContaining(appL10n.assistantVoiceModeHint), findsOneWidget);
    await tap(appL10n.assistantVoiceModelResume);
    expect(model.downloads, 2);
    model.finish();
    await tester.pumpAndSettle();
    final toggle = find.byKey(const ValueKey('assistant-voice-mode'));
    expect(tester.widget<SettingsSwitchTile>(toggle).value, isTrue);
    await tap(appL10n.assistantVoiceMode);
    expect(tester.widget<SettingsSwitchTile>(toggle).value, isFalse);
    expect(find.textContaining(appL10n.assistantVoiceModeManual), findsOneWidget);
    await tap(appL10n.commonDelete);
    await tap(appL10n.commonCancel);
    expect(model.removals, 0);
    await tap(appL10n.commonDelete);
    await tap(appL10n.commonDelete);
    expect(model.removals, 1);
    expect(tester.takeException(), isNull);
  });
}
