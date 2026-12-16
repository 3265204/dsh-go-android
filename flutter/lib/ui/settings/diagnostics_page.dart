import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../diagnostics/diagnostics_bundle.dart';
import '../../diagnostics/redact.dart';
import '../../diagnostics/system_ime_diagnostics.dart';
import '../../runtime/runtime_state.dart';
import '../../runtime/runtime_bridge.dart';
import '../../state/core/android_features.dart';
import '../../state/account/app_info.dart';
import '../../state/settings/settings_state.dart';
import '../common/list_page_row.dart';
import '../engine/diagnostics_export_card.dart';
import '../engine/engine_screen.dart' show shortRuntimeVersion;
import '../engine/engine_status.dart';
import '../shell/page_frame.dart';
import '../phone/phone_control_screen.dart';
import '../theme/app_icons.dart';
import './settings_widgets.dart';
import './direct_engine_settings.dart';
import '../common/brief_notice.dart';

// SPDX-FileCopyrightText: 2026 CikeSeven
// SPDX-License-Identifier: MIT
// See THIRD_PARTY_NOTICES.md.

/// Export bounded recent logs from this phone and inspect local runtime status.
class DiagnosticsPage extends ConsumerWidget {
  const DiagnosticsPage({super.key});

  static Map<String, Object?> report({
    required LocalRuntimeState runtime,
    required AppSettings settings,
    required int logLines,
  }) {
    final s = runtime.status;
    return {
      'app': AppInfo.version,
      'runtime': {...DiagnosticsBundle.runtimeFacts(s), 'logLines': logLines},
      'connection': s.isRunning ? 'local_ready' : 'not_ready',
      'settings': {
        'hasApiKey': settings.hasApiKey,
        'themeMode': settings.themeMode.name,
        'autoStartLocal': settings.autoStartLocal,
        'autoApproveCommands': settings.autoApproveCommands,
      },
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final runtime = ref.watch(localRuntimeProvider);
    final settings = ref.watch(settingsProvider);
    final status = runtime.status;
    Future<void> copyReport() async {
      final json = const JsonEncoder.withIndent('  ').convert(
        redactJson(report(runtime: runtime, settings: settings, logLines: ref.read(localRuntimeLogsProvider).length)),
      );
      await Clipboard.setData(ClipboardData(text: json));
      if (context.mounted) {
        showBriefNotice(context, l10n.pluginsDiagnosticsCopied);
      }
    }

    return AppPage.list(
      title: l10n.pluginsDiagnostics,
      subtitle: Text(l10n.phoneDiagnosticsNote),
      children: [
        DiagnosticsExportCard(
          title: l10n.phoneDiagnosticsExport,
          extra: [
            ListPageRow(
              icon: AppIcons.copy,
              title: l10n.pluginsCopyDiagnostics,
              subtitle: l10n.pluginsDiagnosticsContents,
              onTap: copyReport,
            ),
          ],
        ),
        SettingsSection(
          title: l10n.pluginsRuntime,
          children: [
            InfoRow(label: l10n.commonStatus, value: EngineStatusView.of(runtime).label),
            InfoRow(label: l10n.pluginsArchitecture, value: status.abi ?? '—', mono: true),
            InfoRow(label: l10n.pluginsBundledVersion, value: shortRuntimeVersion(status.bundledVersion), mono: true),
            InfoRow(
              label: l10n.pluginsInstalledVersion,
              value: shortRuntimeVersion(status.installedVersion),
              mono: true,
            ),
            RuntimeLaunchFacts(status: status),
            InfoRow(label: 'DSH', value: status.dshVersion ?? '—', mono: true),
            InfoRow(label: 'Node.js', value: status.nodeVersion ?? '—', mono: true),
            if (humanizeRuntimeError(status.error) case final explanation?)
              InfoRow(label: l10n.pluginsErrorLabel, value: explanation),
          ],
        ),
        SettingsSection(
          title: l10n.pluginsConnection,
          children: [
            InfoRow(
              label: l10n.pluginsClient,
              value: status.isRunning ? l10n.pluginsConnectedHost(l10n.commonThisPhone) : l10n.commonNotConnected,
            ),
            InfoRow(label: 'API Key', value: settings.hasApiKey ? l10n.pluginsConfigured : l10n.commonNotSet),
          ],
        ),
        const SystemImeDiagnosticsSection(),
        if (ref.watch(androidSystemFeaturesProvider)) ...[const SizedBox(height: 24), const DirectEngineSettings()],
      ],
    );
  }
}

/// Only this visible, user-owned section can start a native consent request.
class SystemImeDiagnosticsSection extends ConsumerStatefulWidget {
  const SystemImeDiagnosticsSection({super.key});

  @override
  ConsumerState<SystemImeDiagnosticsSection> createState() => _SystemImeDiagnosticsSectionState();
}

class _SystemImeDiagnosticsSectionState extends ConsumerState<SystemImeDiagnosticsSection> with WidgetsBindingObserver {
  late final SystemImeDiagnostics _diagnostics;
  ModalRoute<dynamic>? _route;

  @override
  void initState() {
    super.initState();
    _diagnostics = ref.read(systemImeDiagnosticsProvider);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    if (_route?.isCurrent == false) _diagnostics.cancelPending(notify: false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A native consent dialog makes Flutter inactive without leaving the Activity.
    // Native onActivityPaused also revokes consent when the user actually leaves.
    if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      _diagnostics.cancelPending();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _diagnostics.cancelPending(notify: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _diagnostics,
    builder: (context, _) {
      final l10n = context.l10n;
      final evidence = _diagnostics.evidence;
      // HarmonyOS records this app's own window geometry: no privileged log, nothing to grant.
      final ohos = ref.watch(operatingSystemProvider) == 'ohos';
      final status = _diagnostics.collecting
          ? l10n.systemImeCollecting
          : switch (evidence?.code) {
              null => l10n.systemImeNotCollected,
              'ok' => l10n.systemImeRetained,
              'noEvents' => l10n.systemImeNoEvents,
              'unavailable' => ohos ? l10n.systemImeOhosUnavailable : l10n.systemImeUnavailable,
              'unsupported' => l10n.systemImeUnsupported,
              'denied' => l10n.systemImeDenied,
              'cancelled' => l10n.systemImeCancelled,
              'busy' => l10n.systemImeBusy,
              'timeout' => l10n.systemImeTimeout,
              'limitExceeded' => l10n.systemImeLimitExceeded,
              _ => l10n.systemImeFailed,
            };
      return SettingsSection(
        title: ohos ? l10n.systemImeOhosTitle : l10n.systemImeTitle,
        children: [
          SettingsTile(
            icon: AppIcons.exportLog,
            title: ohos ? l10n.systemImeOhosCollect : l10n.systemImeCollect,
            subtitle: ohos ? l10n.systemImeOhosPrivacy : l10n.systemImePrivacy,
            onTap: _diagnostics.collecting
                ? null
                : () => _diagnostics.collect(isCurrent: () => mounted && (_route?.isCurrent ?? true)),
            tinted: false,
          ),
          SettingsTile(title: status, subtitle: l10n.systemImeEvidenceLimits),
          InfoRow(label: l10n.systemImeEventCount, value: '${evidence?.events.length ?? 0} / 64'),
          if (evidence != null)
            InfoRow(
              label: l10n.systemImeCapturedAt,
              value: DateTime.fromMillisecondsSinceEpoch(evidence.capturedAt).toString().split('.').first,
            ),
          if (evidence?.code == 'unavailable' && !ohos)
            SettingsTile(
              icon: AppIcons.permissions,
              title: l10n.systemImePermissions,
              subtitle: l10n.systemImePermissionsHint,
              onTap: () {
                _diagnostics.cancelPending();
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PhoneControlScreen()));
              },
              tinted: false,
            ),
          SettingsTile(
            icon: AppIcons.clearAll,
            title: l10n.systemImeClear,
            subtitle: l10n.systemImeMemory,
            onTap: evidence != null || _diagnostics.collecting ? _diagnostics.clear : null,
            tinted: false,
          ),
        ],
      );
    },
  );
}

/// The engine process as the native side observes it (never the saved
/// preference), then the latest launch attempt, kept after it exits.
class RuntimeLaunchFacts extends StatelessWidget {
  const RuntimeLaunchFacts({super.key, required this.status});
  final RuntimeStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String method(String mode) => switch (mode) {
      'direct' => l10n.phoneLaunchDirect,
      'proot' => l10n.phoneLaunchCompatible,
      'tawcroot' => l10n.phoneLaunchTawcroot,
      'ohos-embedded' => l10n.harmonyLaunchEmbedded,
      _ => l10n.phoneLaunchNotObserved,
    };
    // One child of the card: keep SheetGroup's 2dp between its rows.
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        InfoRow(
          label: l10n.phoneActualLaunchMode,
          value: switch (status.currentExecutionMode) {
            final String mode => method(mode),
            null => l10n.phoneLaunchNotObserved,
          },
        ),
        // A live process is that launch: the attempt only adds news once it ended.
        if (status.launchSelectedMode case final selected? when status.currentExecutionMode == null)
          InfoRow(label: l10n.phoneLastLaunchSelection, value: method(selected)),
        if (status.directEngineFallbackReason case final reason?)
          InfoRow(
            label: l10n.phoneDirectRejectedReason,
            value: switch (reason) {
              'incompatibleFiles' => l10n.phoneDirectIncompatibleFiles,
              'notEnoughSpace' => l10n.phoneDirectNotEnoughSpace,
              'migrationFailed' => l10n.phoneDirectMigrationFailed,
              'directFailed' => l10n.phoneDirectLaunchFailed,
              'tawcrootFailed' => l10n.phoneTawcLaunchFailed,
              'tawcrootUnsupported' => l10n.phoneTawcUnsupported,
              'tawcrootNotBundled' || 'tawcrootApiTooOld' => l10n.phoneTawcUnavailable,
              'safeRecovery' => l10n.phoneSafeMode,
              _ => l10n.phoneLaunchNotObserved,
            },
          ),
        if (status.launchFailureReason case final reason?)
          InfoRow(
            label: l10n.phoneLaunchFailureReason,
            value: reason == 'startFailed'
                ? l10n.phoneLaunchStartFailed
                : reason == 'ohos_node_exited'
                ? l10n.harmonyLaunchNodeExited
                : reason.startsWith('exit:') && int.tryParse(reason.substring(5)) != null
                ? l10n.phoneLaunchExited(reason.substring(5))
                : l10n.phoneLaunchNotObserved,
          ),
      ],
    );
  }
}
