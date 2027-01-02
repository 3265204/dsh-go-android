import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../update/downloader.dart';
import '../../update/update_config.dart';
import '../../update/update_http.dart';
import 'sensevoice_files.dart';

/// Android's private files directory. Only a complete, verified model has a ready marker.
Future<Directory> assistantVoiceDirectory() async =>
    Directory('${(await getApplicationSupportDirectory()).path}/assistant-voice/sensevoice-v1');

typedef VoiceModelFile = ({String name, int size, String sha256, List<String> urls});

enum VoiceModelPhase { missing, downloading, verifying, cancelling, paused, ready, failed, removing, removeFailed }

class VoiceModelStatus {
  const VoiceModelStatus(
    this.phase, {
    this.received = 0,
    this.failure,
    this.voiceMode = false,
    this.savingMode = false,
    this.modeFailed = false,
  });

  final VoiceModelPhase phase;
  final int received;
  final DownloadFailure? failure;
  final bool voiceMode;
  final bool savingMode;
  final bool modeFailed;
}

// Keep the download alive across onboarding steps and settings navigation.
final assistantVoiceModelProvider = AsyncNotifierProvider<AssistantVoiceModel, VoiceModelStatus>(
  AssistantVoiceModel.new,
);

/// Downloads only on an explicit request. No engine connection or microphone permission is needed.
class AssistantVoiceModel extends AsyncNotifier<VoiceModelStatus> {
  AssistantVoiceModel({
    this.directory = assistantVoiceDirectory,
    this.files = senseVoiceFiles,
    this.preferences = SharedPreferences.getInstance,
    UpdateHttp? http,
  }) : _http = http ?? IoUpdateHttp();

  static const _modeKey = 'assistant_voice_mode';
  final Future<Directory> Function() directory;
  final Future<SharedPreferences> Function() preferences;
  final List<VoiceModelFile> files;
  final UpdateHttp _http;
  CancelToken? _cancel;

  int get total => files.fold<int>(0, (sum, file) => sum + file.size);

  @override
  Future<VoiceModelStatus> build() {
    ref.onDispose(() => _cancel?.cancel());
    return _inspect();
  }

  Future<VoiceModelStatus> _inspect({DownloadFailure? failure}) async {
    try {
      final dir = await directory();
      final ready = File('${dir.path}/ready');
      var complete = true;
      var received = 0;
      for (final file in files) {
        final target = File('${dir.path}/${file.name}');
        final part = File('${target.path}.part');
        if (await target.exists() && await target.length() == file.size) {
          received += file.size;
        } else {
          complete = false;
          if (await part.exists()) received += (await part.length()).clamp(0, file.size).toInt();
        }
      }
      if (await ready.exists()) {
        if (complete) return await _ready();
        await ready.delete();
      }
      if (failure != null) return VoiceModelStatus(VoiceModelPhase.failed, received: received, failure: failure);
      return VoiceModelStatus(received > 0 ? VoiceModelPhase.paused : VoiceModelPhase.missing, received: received);
    } on Exception {
      return const VoiceModelStatus(VoiceModelPhase.failed, failure: DownloadFailure.storage);
    }
  }

  void _show(VoiceModelStatus next) {
    if (ref.mounted) state = AsyncData(next);
  }

  // An existing model alone never implies consent to start dictation on launch.
  Future<({bool enabled, bool failed})> _mode({bool? save, bool previous = false}) async {
    try {
      final prefs = await preferences();
      var failed = false;
      if (save != null) {
        try {
          failed = !await prefs.setBool(_modeKey, save);
        } on Exception {
          failed = true;
        }
        // SharedPreferences updates its cache before the platform accepts the write.
        if (failed) await prefs.reload();
      }
      final enabled = prefs.get(_modeKey) == true;
      return (enabled: enabled, failed: failed || (save != null && enabled != save));
    } on Exception {
      return (enabled: previous, failed: true);
    }
  }

  Future<VoiceModelStatus> _ready({bool? save, bool previous = false}) async {
    final mode = await _mode(save: save, previous: previous);
    return VoiceModelStatus(VoiceModelPhase.ready, received: total, voiceMode: mode.enabled, modeFailed: mode.failed);
  }

  /// Changing automatic dictation leaves the downloaded model available for manual input.
  Future<void> setVoiceMode(bool enabled) async {
    final current = state.value;
    if (current == null || current.phase != VoiceModelPhase.ready || current.savingMode) return;
    _show(VoiceModelStatus(VoiceModelPhase.ready, received: total, voiceMode: current.voiceMode, savingMode: true));
    _show(await _ready(save: enabled, previous: current.voiceMode));
  }

  /// Explicitly download and enable voice mode. No preference is set until all pinned files verify.
  Future<void> download() async {
    final previous = state.value;
    if (previous == null ||
        !const {VoiceModelPhase.missing, VoiceModelPhase.paused, VoiceModelPhase.failed}.contains(previous.phase)) {
      return;
    }
    final token = _cancel = CancelToken();
    void progress(VoiceModelPhase phase, int received) {
      if (!token.isCancelled) _show(VoiceModelStatus(phase, received: received));
    }

    progress(VoiceModelPhase.downloading, previous.received);
    try {
      final dir = await directory();
      final downloader = ApkDownloader(http: _http, directory: dir);
      var completed = 0;
      for (final file in files) {
        final outcome = await downloader.download(
          fileName: file.name,
          sha256: file.sha256,
          expectedSize: file.size,
          urls: [for (final url in file.urls) DownloadUrl(Uri.parse(url), mirrorId: null, label: 'SenseVoice')],
          cancel: token,
          onProgress: (p) => progress(VoiceModelPhase.downloading, completed + p.received),
          onVerifying: () => progress(VoiceModelPhase.verifying, completed + file.size),
        );
        if (token.isCancelled || outcome is DownloadCancelled) {
          _show(await _inspect());
          return;
        }
        if (outcome is DownloadFailed) {
          _show(await _inspect(failure: outcome.failure));
          return;
        }
        completed += file.size;
      }
      // Creating an empty file publishes readiness in a single filesystem operation.
      _cancel = null;
      await File('${dir.path}/ready').create();
      _show(await _ready(save: true));
    } on Exception {
      _show(await _inspect(failure: DownloadFailure.storage));
    } finally {
      _cancel = null;
    }
  }

  /// Stop the transfer without discarding bytes already written.
  void cancel() {
    final token = _cancel;
    if (token == null || token.isCancelled) return;
    token.cancel();
    _show(VoiceModelStatus(VoiceModelPhase.cancelling, received: state.value!.received));
  }

  /// Withdraw readiness before deleting either the model or the vocabulary.
  Future<void> remove() async {
    if (state.value?.savingMode == true) return;
    final phase = state.value?.phase;
    if (!const {
      VoiceModelPhase.ready,
      VoiceModelPhase.paused,
      VoiceModelPhase.failed,
      VoiceModelPhase.removeFailed,
    }.contains(phase)) {
      return;
    }
    _show(const VoiceModelStatus(VoiceModelPhase.removing));
    try {
      final dir = await directory();
      final ready = File('${dir.path}/ready');
      if (await ready.exists()) await ready.delete();
      final mode = await _mode(save: false);
      if (await dir.exists()) await dir.delete(recursive: true);
      _show(VoiceModelStatus(mode.failed ? VoiceModelPhase.removeFailed : VoiceModelPhase.missing));
    } on Exception {
      _show(const VoiceModelStatus(VoiceModelPhase.removeFailed));
    }
  }
}
