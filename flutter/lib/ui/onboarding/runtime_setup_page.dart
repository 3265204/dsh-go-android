import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../runtime/runtime_bridge.dart';
import '../../runtime/runtime_state.dart';
import '../../state/core/android_features.dart';
import '../common/app_dialog.dart';
import '../common/app_sheet.dart';
import '../common/progress_halo.dart';
import '../engine/diagnostics_export_card.dart';
import '../engine/engine_status.dart';
import '../engine/log_view.dart';
import '../shell/adaptive/adaptive_layout.dart' show WindowClass;
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import './onboarding_scaffold.dart';
import './setup_progress.dart';

/// Unpacks the bundled Linux runtime (about 150 MB of xz into about 750 MB;
/// the exact figures are in its manifest, see `local_footprint.dart`).
///
/// The screen is meant to be calm: one slowly filling halo, a percentage, one
/// short line about what is happening, and a rough time estimate. Logs are one
/// tap away but never on screen by default. On failure the halo turns the danger
/// colour and the page offers retry, logs and a diagnostics export.
class RuntimeSetupPage extends ConsumerStatefulWidget {
  const RuntimeSetupPage({super.key, required this.onDone, this.leading});

  /// Called once, shortly after the runtime is installed.
  final VoidCallback onDone;

  /// Top-left key (the back key when opened from settings).
  final Widget? leading;

  @override
  ConsumerState<RuntimeSetupPage> createState() => _RuntimeSetupPageState();
}

class _RuntimeSetupPageState extends ConsumerState<RuntimeSetupPage> {
  bool _upgrade = false;
  Timer? _finishTimer;

  @override
  void initState() {
    super.initState();
    final status = ref.read(localRuntimeProvider).status;
    _upgrade = status.phase == RuntimePhase.notInstalled && status.installedVersion != null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(setupRuntimeProvider) == SetupRuntime.absent) _install();
    });
  }

  /// Through the one entry ([runtimeInstallProvider]): a request while an
  /// unpack is on its way is that same unpack.
  void _install({bool dropKept = false}) {
    // Sample the time left from the start.
    ref.read(installEtaProvider);
    unawaited(ref.read(runtimeInstallProvider.notifier).install(dropKept: dropKept));
  }

  Future<void> _confirmDiscardKept() async {
    final l10n = context.l10n;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l10n.setupDiscardKeptTitle),
        content: Text(l10n.setupDiscardKeptBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(l10n.commonCancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: DshColors.of(dialog).danger),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l10n.shellRuntimeContinueWithoutKept, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted && ref.read(localRuntimeProvider).status.keepFailed) {
      _install(dropKept: true);
    }
  }

  void _scheduleFinish() {
    if (_finishTimer != null) return;
    // Let the ring fill, 100 and then the check land, and the light go out before moving on.
    _finishTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted && ref.read(setupRuntimeProvider) == SetupRuntime.ready) widget.onDone();
    });
  }

  @override
  void dispose() {
    _finishTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(localRuntimeProvider);
    final view = ref.watch(setupRuntimeProvider);
    // Keep progress visible while a log or recovery sheet is open.
    if (view == SetupRuntime.ready && ModalRoute.isCurrentOf(context) != false) {
      _scheduleFinish();
    } else {
      _finishTimer?.cancel();
      _finishTimer = null;
    }
    return _progress(context, state, view);
  }

  Widget _progress(BuildContext context, LocalRuntimeState state, SetupRuntime view) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = DshColors.of(context);
    final progress = state.progress;
    final fraction = switch (view) {
      SetupRuntime.ready => 1.0,
      SetupRuntime.unpacking => progress?.fraction,
      SetupRuntime.failed => 0.0,
      SetupRuntime.absent => null,
    };

    final title = switch (view) {
      SetupRuntime.absent ||
      SetupRuntime.unpacking => _upgrade ? l10n.shellRuntimeUpdating : l10n.shellRuntimePreparing,
      SetupRuntime.ready => l10n.shellRuntimeReady,
      SetupRuntime.failed => l10n.shellRuntimeIncomplete,
    };
    final body = switch (view) {
      SetupRuntime.absent ||
      SetupRuntime.unpacking => _upgrade ? l10n.shellRuntimeFilesKept : l10n.shellRuntimeFirstSetup,
      SetupRuntime.ready => l10n.shellRuntimeContinuing,
      SetupRuntime.failed when state.status.keepFailed => l10n.shellRuntimeRestoreFailed,
      SetupRuntime.failed => humanizeRuntimeError(state.status.error) ?? l10n.shellRuntimeExtractFailed,
    };
    final meta = view == SetupRuntime.unpacking ? installMetaLine(l10n, progress, ref.watch(installEtaProvider)) : null;
    final ohos = ref.watch(operatingSystemProvider) == 'ohos';
    // A phone on its side: a smaller ring, so the page fits without scrolling.
    final short = MediaQuery.sizeOf(context).height < WindowClass.compactHeight;
    return OnboardingScaffold(
      leading: widget.leading,
      children: [
        const Spacer(flex: 3),
        Center(
          child: ProgressHalo(
            value: fraction,
            size: short ? 128 : 184,
            strokeWidth: 4,
            color: view == SetupRuntime.failed ? colors.danger : null,
            // The percentage reads the ring as drawn, so the two climb together.
            builder: (context, shown, _) => AnimatedSwitcher(
              duration: AppMotion.of(context, AppMotion.emphasized),
              switchInCurve: AppMotion.enter,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(scale: Tween(begin: 0.85, end: 1.0).animate(animation), child: child),
              ),
              child: switch (view) {
                // One figure from the unpack to done: it rolls on to 100 with the ring, then the check.
                SetupRuntime.unpacking || SetupRuntime.ready => SetupFigure(
                  key: const ValueKey('figure'),
                  value: shown,
                  done: view == SetupRuntime.ready,
                  check: Icon(AppIcons.done, size: 48, color: scheme.primary),
                ),
                SetupRuntime.failed => Icon(
                  AppIcons.attention,
                  key: const ValueKey('failed'),
                  size: 44,
                  color: colors.danger,
                ),
                SetupRuntime.absent => const SizedBox.shrink(key: ValueKey('waiting')),
              },
            ),
          ),
        ),
        SizedBox(height: short ? 20 : 36),
        AnimatedSwitcher(
          duration: AppMotion.of(context, AppMotion.standard),
          child: Text(title, key: ValueKey(title), textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
        ),
        const SizedBox(height: 6),
        AnimatedSwitcher(
          duration: AppMotion.of(context, AppMotion.standard),
          child: Text(
            body,
            key: ValueKey(body),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: math.max(20, MediaQuery.textScalerOf(context).scale(12) * 1.5),
          child: meta == null
              ? null
              : Text(
                  meta,
                  textAlign: TextAlign.center,
                  style: AppType.tabular(theme.textTheme.bodySmall!.copyWith(color: colors.textTertiary)),
                ),
        ),
        const Spacer(flex: 2),
        if (view == SetupRuntime.failed) ...[
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => showRuntimeLogSheet(context, title: l10n.shellInstallLogs),
                  child: Text(l10n.commonViewLogs, textAlign: TextAlign.center),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => _install(),
                  child: Text(l10n.commonRetry, textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Center(
            // Quiet like the links below it: a way to get help, not the next step.
            child: TextButton(
              onPressed: () => unawaited(showDiagnosticsExportSheet(context)),
              style: TextButton.styleFrom(foregroundColor: scheme.onSurfaceVariant),
              child: Text(l10n.phoneDiagnosticsExport, textAlign: TextAlign.center),
            ),
          ),
        ] else
          // One quiet line instead of a card: what matters while it runs.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(AppIcons.localOnly, size: 16, color: colors.textTertiary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  ohos && view == SetupRuntime.unpacking ? l10n.harmonySetupStay : l10n.shellRuntimeLocalOnly,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: colors.textTertiary),
                ),
              ),
            ],
          ),
        const SizedBox(height: 8),
        if (view != SetupRuntime.failed)
          Center(
            child: TextButton(
              onPressed: () => showRuntimeLogSheet(context, title: l10n.shellInstallLogs),
              style: TextButton.styleFrom(foregroundColor: scheme.onSurfaceVariant),
              child: Text(l10n.commonViewLogs, textAlign: TextAlign.center),
            ),
          )
        else if (state.status.keepFailed)
          // The way out when kept files cannot go back: quiet, in the log link's place.
          Center(
            child: TextButton(
              onPressed: () => unawaited(_confirmDiscardKept()),
              style: TextButton.styleFrom(foregroundColor: scheme.onSurfaceVariant),
              child: Text(l10n.shellRuntimeContinueWithoutKept, textAlign: TextAlign.center),
            ),
          ),
      ],
    );
  }
}

/// Glass sheet with the live runtime log (setup and engine screens).
Future<void> showRuntimeLogSheet(BuildContext context, {String? title}) {
  return showAppSheet<void>(
    context,
    heightFactor: 0.72,
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final logs = ref.watch(localRuntimeLogsProvider);
        return Column(
          children: [
            SheetHeader(
              title ?? context.l10n.shellEngineLogs,
              actions: [
                IconButton(
                  tooltip: context.l10n.commonCopy,
                  icon: const Icon(AppIcons.copy, size: 20),
                  onPressed: logs.isEmpty ? null : () => LogActions.copy(context, logs),
                ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(kSheetGutter, 0, kSheetGutter, 16),
                child: LogView(lines: logs),
              ),
            ),
          ],
        );
      },
    ),
  );
}
