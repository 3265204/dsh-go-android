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
import './diagnostic_runtime_log.dart';
import './app_error_log.dart';
import './redact.dart';
import './zip_writer.dart';

// The diagnostics bundle, one ZIP a user can attach to a
// bug report. Gathered into a [DiagnosticsSnapshot] first, so the archive
// itself is built by pure functions (and tested as such).
//
//   dsh-go-diagnostics-20261024-153012.zip
//   ├── summary.json       app and DSH versions, device, Android, runtime
//   │                      manifest, engine state, connection kind
//   ├── settings.json      app settings, secrets reduced to "set or not"
//   ├── crash.json         the last crash classification (when there is one)
//   ├── app-evidence.json  bounded failure evidence the native side kept
//   ├── engine.log         recent runtime lifecycle events
//   ├── failure.log        runtime events around the last failure, when available
//   └── app-errors.json    the app's own error log (when there are errors)
//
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
}

abstract final class DiagnosticsBundle {
  static const mime = 'application/zip';

  /// `dsh-go-diagnostics-20261024-153012.zip` (ASCII: it travels through
  /// share targets and mail clients).
  static String fileName(DateTime at) {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'dsh-go-diagnostics-${at.year}${two(at.month)}${two(at.day)}-'
        '${two(at.hour)}${two(at.minute)}${two(at.second)}.zip';
  }

  static Map<String, Object?> summary(DiagnosticsSnapshot s) {
    final status = s.status;
    return {
      'generatedAt': s.at.toUtc().toIso8601String(),
      'timeZoneOffsetMinutes': s.at.timeZoneOffset.inMinutes,
      'app': {'version': AppInfo.version, ...s.native.app},
      'device': s.native.device,
      'runtime': runtimeFacts(status),
      'manifest': s.native.manifest,
      'phone': {
        'available': s.phone.ready,
        if (s.phone.ready) ...{
          'enabled': s.phone.enabled,
          'bridgeListening': s.phone.bridgeListening,
          'a11y': {'enabled': s.phone.a11y.enabled, 'serviceConnected': s.phone.a11y.serviceConnected},
        },
      },
      'connection': status.isRunning ? 'local_ready' : 'not_ready',
      'performance': s.performance,
      'evidence': diagnosticEvidenceFacts(s.native.evidence),
    };
  }

  static final _symbol = RegExp(r'^[A-Za-z0-9_.+:-]{1,128}$');

  static String? _identifier(String? value) => value != null && _symbol.hasMatch(value) ? value : null;

  /// Status codes only. Runtime endpoints, launch credentials and exception
  /// bodies are not part of either the Settings summary or the ZIP.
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
    return [
      jsonFile('summary.json', summary(s)),
      jsonFile('settings.json', settingsSummary(s.settings)),
      if (crash != null) jsonFile('crash.json', crash),
      if (s.native.evidence.isNotEmpty) jsonFile('app-evidence.json', diagnosticEvidenceFacts(s.native.evidence)),
      if (s.engineLog.isNotEmpty) text('engine.log', log(s.engineLog)),
      if (s.failureLog.isNotEmpty) text('failure.log', log(s.failureLog)),
      if (s.appErrors.isNotEmpty)
        jsonFile('app-errors.json', s.appErrors.map((error) => error.toDiagnosticJson()).toList()),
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
  );
}
