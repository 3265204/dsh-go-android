import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../phone/phone_channel.dart';
import '../runtime/runtime_bridge.dart';
import '../performance/performance_state.dart';
import '../runtime/runtime_state.dart';
import '../state/account/app_info.dart';
import '../state/settings/settings_state.dart';
import '../state/phone/phone_state.dart' show phoneChannelProvider;
import './diagnostics_channel.dart';
import './diagnostic_index.dart';
import './model_events.dart';
import './diagnostic_runtime_log.dart';
import './app_error_log.dart';
import './redact.dart';
import './zip_writer.dart';

// The diagnostics bundle, one ZIP a user can attach to a
// bug report. Gathered into a [DiagnosticsSnapshot] first, so the archive
// itself is built by pure functions (and tested as such).
//
// README.txt indexes app/, runtime/, model/ and phone/. Each event belongs
// to exactly one section; summaries never embed the same evidence again.
// Export structured events and metadata only; raw engine payloads stay on the device.

/// Most engine log lines a bundle carries (the native in-memory log's size).
const diagnosticsLogLines = 2000;

/// Everything a bundle is made of, read from the app and Android.
class DiagnosticsSnapshot {
  const DiagnosticsSnapshot({
    required this.at,
    required this.status,
    required this.settings,
    this.native = const NativeDiagnostics(),
    this.phone = const PhoneStatus.notReady(),
    this.performance = const {},
    this.engineLog = const [],
    this.failureLog = const [],
    this.appErrors = const [],
    this.recentModelEvents = const [],
  });

  final DateTime at;
  final RuntimeStatus status;
  final AppSettings settings;
  final NativeDiagnostics native;

  /// A current local status sample; notReady means no observation, not disabled.
  final PhoneStatus phone;

  final Map<String, Object?> performance;
  final List<String> engineLog;
  final List<String> failureLog;
  final List<AppErrorRecord> appErrors;
  final List<Map<String, Object?>> recentModelEvents;
}

abstract final class DiagnosticsBundle {
  static const mime = 'application/zip';

  /// `dsh-android-diagnostics-20261024-153012.zip` (ASCII: it travels through
  /// share targets and mail clients).
  static String fileName(DateTime at) {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'dsh-android-diagnostics-${at.year}${two(at.month)}${two(at.day)}-'
        '${two(at.hour)}${two(at.minute)}${two(at.second)}.zip';
  }

  static Map<String, Object?> summary(DiagnosticsSnapshot s) {
    return {
      'generatedAt': s.at.toUtc().toIso8601String(),
      'timeZoneOffsetMinutes': s.at.timeZoneOffset.inMinutes,
      'app': {
        'version': s.native.app['versionName'] ?? AppInfo.version,
        ...s.native.app,
      },
      'device': s.native.device,
      'performance': s.performance,
    };
  }

  static Map<String, Object?> phoneFacts(PhoneStatus phone) {
    if (!phone.ready) return {'available': false};
    final background = phone.background;
    final shizuku = background.shizuku;
    return {
      'available': true,
      'enabled': phone.enabled,
      'bridgeListening': phone.bridgeListening,
      'a11y': {'enabled': phone.a11y.enabled, 'serviceConnected': phone.a11y.serviceConnected},
      'background': {
        'mode': background.effectiveMode.name,
        'ready': background.effectiveReady,
        'shizuku': {'running': shizuku.running, 'granted': shizuku.granted},
        if (background.privileged != null)
          'keep': {'enabled': background.keep.enabled, 'phase': background.keep.phase.name},
        if (background.parallelism case final slots?)
          'slots': {'held': slots.heldSlots, 'limit': slots.effectiveLimit},
      },
    };
  }

  static final _symbol = RegExp(r'^[A-Za-z0-9_.+:-]{1,128}$');

  static String? _identifier(String? value) => value != null && _symbol.hasMatch(value) ? value : null;

  /// Status codes only. Runtime endpoints, launch credentials and exception
  /// bodies are not part of the ZIP.
  static Map<String, Object?> runtimeFacts(RuntimeStatus status) => {
    'phase': status.phase.name,
    for (final entry in status.launchDiagnostics.entries)
      entry.key: entry.value is String ? _identifier(entry.value as String) : entry.value,
    'mode': status.mode.name,
    'safeState': status.safeState.name,
    'safeReason': _identifier(status.safeReason),
    'strikes': status.strikes,
    'autoSafe': status.autoSafe,
    'abi': _identifier(status.abi),
    'bundledVersion': _identifier(status.bundledVersion),
    'installedVersion': _identifier(status.installedVersion),
    'dshVersion': _identifier(status.dshVersion),
    'nodeVersion': _identifier(status.nodeVersion),
    'hasError': status.error != null,
  };

  /// The app's settings; the API key only as whether one is set.
  static Map<String, Object?> settingsSummary(AppSettings s) => {
    'hasApiKey': s.hasApiKey,
    'customProviders': s.customProviderIds.length,
    'themeMode': s.themeMode.name,
    'autoStartLocal': s.autoStartLocal,
    'autoStartLocalExplicit': s.autoStartLocalExplicit,
    'autoApproveCommands': s.autoApproveCommands,
    'phoneStorage': s.phoneStorage,
    'webPhoneLayout': s.webPhoneLayout,
    'foldCompletedTurns': s.foldCompletedTurns,
    'visualReplies': s.visualReplies,
  };

  /// The native crash classification: the last unexpected exit and, when it
  /// is a different one, the main profile's last failure. Null without
  /// either.
  static Map<String, Object?>? crash(RuntimeStatus status) {
    final latest = status.failure;
    final main = status.mainFailure;
    if (latest == null && main == null) return null;
    final sameAsLatest = latest != null && main != null && main.at == latest.at && main.kind == latest.kind;
    return {
      if (latest != null) 'latest': _failure(latest),
      if (main != null && !sameAsLatest) 'mainProfile': _failure(main),
    };
  }

  static Map<String, Object?> _failure(RuntimeFailure f) => {
    'kind': f.kind.name,
    'at': f.at.toUtc().toIso8601String(),
    'exitCode': f.exitCode,
    'safeMode': f.safeMode,
    'upSeconds': f.upSeconds,
  };

  /// The archive's files, every string redacted.
  static List<ZipEntry> entries(DiagnosticsSnapshot s) {
    const json = JsonEncoder.withIndent('  ');
    ZipEntry text(String name, String body) => ZipEntry(name, utf8.encode(body));
    ZipEntry jsonFile(String name, Object? value) => text(name, '${json.convert(redactJson(value))}\n');
    String log(List<String> lines) {
      final tail = lines.length > diagnosticsLogLines ? lines.sublist(lines.length - diagnosticsLogLines) : lines;
      return diagnosticRuntimeLog(tail);
    }

    final crash = DiagnosticsBundle.crash(s.status);
    final evidence = diagnosticEvidenceFacts(s.native.evidence);
    final available = evidence['availability'] as Map<String, Object?>;
    final nativeModels = evidence['modelEvents'] as List<Map<String, Object?>>;
    final recent = diagnosticModelEvents(s.recentModelEvents);
    final useMemory = (available['modelEvents'] != 'available' || nativeModels.isEmpty) && recent.isNotEmpty;
    final models = useMemory ? recent : nativeModels;
    // A scheduled retry can be cancelled. Only a recorded start supports
    // describing a later turn completion as following an actual retry.
    final started = <int>{};
    for (final event in models) {
      if (event['group'] case final int group) {
        if (event['outcome'] == 'started') started.add(group);
        if (event['stage'] == 'turn' && started.remove(group)) event['retryStarted'] = true;
      }
    }
    final connections = evidence['connectionEvents'] as List<Map<String, Object?>>;
    final index = diagnosticIndex(
      at: s.at, models: models, connections: connections, availability: available,
      phoneAvailable: s.phone.ready, phase: s.status.phase.name,
    );
    return [
      text('README.txt', redactDiagnostics(index)),
      jsonFile('model/events.json', {
        'availability': available['modelEvents'],
        'source': useMemory ? 'process' : 'native',
        'automaticModelSwitch': 'notSupportedByClient',
        'events': [for (final row in models) {...row, 'detail': modelEventDetail(row)}],
      }),
      jsonFile('phone/status.json', phoneFacts(s.phone)),
      jsonFile('phone/connections.json', {
        'availability': available['connectionEvents'],
        'events': connections,
      }),
      jsonFile('app/summary.json', summary(s)),
      jsonFile('app/settings.json', settingsSummary(s.settings)),
      if (s.native.evidence.isNotEmpty)
        jsonFile('app/evidence.json', {
          'appErrors': evidence['appErrors'],
          'processExits': evidence['processExits'],
          'availability': {'appErrors': available['appErrors'], 'processExits': available['processExits']},
          'limits': evidence['limits'],
        }),
      if (s.appErrors.isNotEmpty)
        jsonFile('app/errors.json', s.appErrors.map((error) => error.toDiagnosticJson()).toList()),
      jsonFile('runtime/status.json', {
        'runtime': runtimeFacts(s.status),
        'manifest': s.native.manifest,
        'connection': s.status.isRunning ? 'local_ready' : 'not_ready',
      }),
      if (crash != null) jsonFile('runtime/crash.json', crash),
      if (s.engineLog.isNotEmpty) text('runtime/engine.log', log(s.engineLog)),
      if (s.failureLog.isNotEmpty) text('runtime/failure.log', log(s.failureLog)),
    ];
  }

  static Uint8List build(DiagnosticsSnapshot s) => buildZip(entries(s), modified: s.at);
}

/// Reads a [DiagnosticsSnapshot] from the app's state and Android. Every
/// source is optional: a part that can't be read is left out.
Future<DiagnosticsSnapshot> collectDiagnostics(Ref ref, DateTime at) async {
  final runtime = ref.read(localRuntimeProvider);
  final logs = ref.read(localRuntimeLogsProvider);
  final settings = ref.read(settingsProvider);
  final bridge = ref.read(runtimeBridgeProvider);
  final channel = ref.read(diagnosticsChannelProvider);
  const wait = Duration(seconds: 5);

  Future<T> attempt<T>(Future<T> Function() read, T fallback) async {
    try {
      return await read().timeout(wait);
    } catch (_) {
      return fallback;
    }
  }

  final native = await attempt(channel.info, const NativeDiagnostics());
  final phone = await attempt(() => ref.read(phoneChannelProvider).status(), const PhoneStatus.notReady());
  // The log file outlives the app process; the in-memory log is the
  // fallback (and what tests see).
  var engineLog = await attempt(channel.engineLog, const <String>[]);
  if (engineLog.isEmpty) {
    engineLog = await attempt(() => bridge.logs(lines: diagnosticsLogLines), logs);
  }
  if (engineLog.isEmpty) engineLog = logs;
  final status = runtime.status;
  final failureLog = status.failure != null || status.mainFailure != null
      ? await attempt(bridge.failureLog, const <String>[])
      : const <String>[];

  return DiagnosticsSnapshot(
    at: at,
    status: status,
    settings: settings,
    native: native,
    phone: phone,
    performance: performanceDiagnostics(ref),
    engineLog: engineLog,
    failureLog: failureLog,
    appErrors: appErrorLog.snapshot(),
    recentModelEvents: modelEventLog.snapshot(),
  );
}
