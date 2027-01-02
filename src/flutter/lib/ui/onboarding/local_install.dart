import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../runtime/local_footprint.dart';
import '../../runtime/runtime_bridge.dart';
import '../../runtime/runtime_state.dart';
import '../../state/engine/engine_control.dart';
import '../../state/engine/hosts_state.dart';
import '../../state/core/onboarding_state.dart';
import '../../state/settings/settings_state.dart';

import '../common/app_dialog.dart';
import '../common/step_transition.dart';
import '../common/usage_privacy_notice.dart';
import '../shell/page_frame.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import './connect_page.dart';
import './legacy_import.dart';
import './onboarding_button.dart';
import './onboarding_scaffold.dart';
import './runtime_setup_page.dart';
import './setup_progress.dart';

/// Missing native support cannot be repaired by opening a removed host page.
Future<void> openLocalInstall(BuildContext context, {bool useWhenDone = false}) async {
  final available = ProviderScope.containerOf(context, listen: false).read(localRuntimeProvider).available;
  if (!available) {
    final l10n = context.l10n;
    await showAppDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.localEnvUnavailable),
        content: Text(l10n.setupRuntimeMissing),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonClose))],
      ),
    );
    return;
  }
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LocalInstallPage(useWhenDone: useWhenDone)));
}

({String title, String action}) localMissingCopy(L10n l10n, {required bool available}) => available
    ? (title: l10n.localEnvNotInstalled, action: l10n.phoneEngineInstallRuntime)
    : (title: l10n.localEnvUnavailable, action: l10n.commonDetails);

/// What installing costs and one 「安装」; then the same progress as first
/// run. Once installed the engine starts, and a phone with no model yet goes
/// on to 「连接 DeepSeek」.
///
/// The back key leaves at any point: an install already running carries on
/// in the background (its notification shows the progress) and this page
/// picks it up again when reopened.
class LocalInstallPage extends ConsumerStatefulWidget {
  const LocalInstallPage({super.key, this.useWhenDone = false});

  /// Make 本机 the active host once installed (opened from the host list).
  final bool useWhenDone;

  @override
  ConsumerState<LocalInstallPage> createState() => _LocalInstallPageState();
}

class _LocalInstallPageState extends ConsumerState<LocalInstallPage> {
  bool _confirmed = false;

  Future<void> _done() async {
    final container = ProviderScope.containerOf(context, listen: false);
    final navigator = Navigator.of(context);
    unawaited(EngineControl.ensureStarted(container));
    if (widget.useWhenDone) container.read(activeHostProvider.notifier).select(HostRef.local);
    if (container.read(settingsProvider).hasModelAccess || container.read(onboardingPrefsProvider).keySkipped) {
      navigator.pop();
      return;
    }
    await navigator.pushReplacement<void, void>(
      MaterialPageRoute(builder: (context) => ConnectPage(onDone: () => Navigator.of(context).pop())),
    );
    // Left without a key or a sign-in: don't bring the step back at launch.
    if (!container.read(settingsProvider).hasModelAccess) {
      await container.read(onboardingPrefsProvider.notifier).setKeySkipped(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final phase = ref.watch(localRuntimeProvider.select((s) => s.status.phase));
    final back = DshIconButton(
      icon: AppIcons.back,
      tooltip: context.l10n.commonBack,
      onPressed: () => Navigator.of(context).maybePop(),
    );
    final ask = !_confirmed && phase == RuntimePhase.notInstalled;
    return AppStepTransition(
      step: ask ? 0 : 1,
      child: ask
          ? LocalInstallConfirmation(
              key: const ValueKey('confirm'),
              leading: back,
              onInstall: () => setState(() => _confirmed = true),
            )
          : KeyedSubtree(
              key: const ValueKey('install'),
              child: RuntimeSetupPage(onDone: () => unawaited(_done()), leading: back),
            ),
    );
  }
}

class LocalInstallConfirmation extends ConsumerWidget {
  const LocalInstallConfirmation({
    super.key,
    this.leading,
    this.firstRun = false,
    this.review = false,
    required this.onInstall,
  });

  final Widget? leading;
  final bool firstRun;
  final bool review;
  final VoidCallback onInstall;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final footprint = ref.watch(localFootprintProvider).value;
    final status = review ? ref.watch(setupRuntimeProvider) : null;
    final title = switch (status) {
      null => l10n.localEnvInstallTitle,
      SetupRuntime.absent || SetupRuntime.unpacking => l10n.shellRuntimePreparing,
      SetupRuntime.failed => l10n.shellRuntimeIncomplete,
      _ => l10n.shellRuntimeReady,
    };
    final colors = DshColors.of(context);
    final unpacked = footprint?.unpackedMb;
    return OnboardingScaffold(
      leading: leading,
      actions: review
          ? OnboardingActions(
              primary: onboardingButton(
                key: const ValueKey('install-local-runtime'),
                onPressed: onInstall,
                label: l10n.commonContinue,
              ),
            )
          : LegacyImport(onInstall: onInstall, installLabel: firstRun ? l10n.setupLocalInstall : l10n.commonInstall),
      children: [
        const Spacer(),
        OnboardingHeader(
          icon: AppIcons.thisPhone,
          title: title,
          message: firstRun && !review ? l10n.setupLocalMessage : l10n.localEnvInstallMessage,
        ),
        const SizedBox(height: 28),
        if (!review && footprint != null && footprint.lowStorage)
          OnboardingFact(
            icon: AppIcons.artifacts,
            text: l10n.localEnvLowStorage(footprint.requiredRoundedMb!),
            color: colors.warning,
          )
        else if (unpacked != null)
          OnboardingFact(icon: AppIcons.artifacts, text: l10n.localEnvFactStorage(LocalFootprint.round(unpacked))),
        OnboardingFact(icon: AppIcons.engine, text: l10n.localEnvFactMemory(LocalFootprint.engineMemoryMb)),
        OnboardingFact(icon: AppIcons.localOnly, text: l10n.shellRuntimeLocalOnly),
        if (firstRun)
          TextButton(
            onPressed: () => showUsagePrivacyNotice(context),
            child: Text(l10n.shellUsagePrivacyNotice, textAlign: TextAlign.center),
          ),
        const Spacer(flex: 2),
      ],
    );
  }
}
