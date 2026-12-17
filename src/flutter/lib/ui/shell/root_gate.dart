import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../launch/launch_state.dart';
import '../../launch/startup_trace.dart';
import '../../runtime/local_footprint.dart';
import '../../runtime/runtime_bridge.dart';
import '../../runtime/runtime_state.dart';
import '../../share_code/guest_fs.dart';
import '../../state/account/notify_state.dart' show launchNoticeShownProvider;
import '../../state/core/android_features.dart';
import '../../state/core/onboarding_state.dart';
import '../../state/engine/engine_control.dart';
import '../../state/engine/hosts_state.dart';
import '../../state/settings/settings_state.dart';
import '../../state/settings/ui_mode_state.dart';
import '../../ui_config/ui_skill.dart';
import '../onboarding/onboarding_flow.dart';
import '../onboarding/setup_progress.dart';

import '../theme/theme.dart';
import '../web/mode_home.dart';
import './brand_mark.dart';

/// A first-run checkpoint records installation consent. The wizard can resume
/// independently of the native unpack, but home and account actions need it.
OnboardingStep? initialOnboardingStep({
  required RuntimeStatus status,
  required bool hasApiKey,
  required OnboardingPrefs prefs,
  bool hasCustomProvider = false,
}) {
  final fresh = !prefs.localDeclined && prefs.setupStep == null && runtimeStepAsks(status);
  if (fresh && !prefs.welcomeSeen) return OnboardingStep.welcome;
  if (!prefs.officialChannelsSeen && status.phase != RuntimePhase.installing) {
    return OnboardingStep.officialChannels;
  }
  if (fresh) return OnboardingStep.runtime;
  final connected = hasApiKey || hasCustomProvider || prefs.keySkipped;
  if (!prefs.localDeclined) {
    switch (prefs.setupStep) {
      case SetupStep.appearance:
        return OnboardingStep.appearance;
      case SetupStep.aiPersonalization:
        return OnboardingStep.aiPersonalization;
      case SetupStep.access:
        return OnboardingStep.access;
      case SetupStep.connect when !connected:
        return OnboardingStep.apiKey;
      case SetupStep.connect || SetupStep.finishing || null:
        break;
    }
  }
  if (setupRuntimeOf(status) != SetupRuntime.ready) {
    if (prefs.localDeclined && status.phase != RuntimePhase.installing) return null;
    return OnboardingStep.installing;
  }
  return connected ? null : OnboardingStep.apiKey;
}

bool runtimeStepAsks(RuntimeStatus status) =>
    status.installedVersion == null &&
    (status.phase == RuntimePhase.notInstalled || status.phase == RuntimePhase.error);

/// App root: waits for settings and the native runtime to report in, then shows
/// onboarding or the home shell, and auto-starts the local engine once per launch
/// (设置 › 引擎 › 打开 App 时自动启动).
class RootGate extends ConsumerStatefulWidget {
  const RootGate({super.key, this.home});

  /// Stands in for [ModeHome] (tests).
  @visibleForTesting
  final Widget? home;

  @override
  ConsumerState<RootGate> createState() => _RootGateState();
}

class _RootGateState extends ConsumerState<RootGate> {
  bool _decided = false;

  bool _launchReady = false;
  OnboardingStep? _step;
  bool _autoStartDone = false;

  bool _firstRun = false;
  bool _moving = false;
  bool _reviewIntro = false;
  bool _skippedAccess = false;
  bool _returnToSummary = false;

  ProviderContainer get _container => ProviderScope.containerOf(context, listen: false);
  OnboardingPrefsController get _prefs => ref.read(onboardingPrefsProvider.notifier);

  void _prepareRuntime() {
    switch (ref.read(setupRuntimeProvider)) {
      case SetupRuntime.absent || SetupRuntime.unpacking:
        // The controller joins an in-flight request or native unpack.
        unawaited(ref.read(runtimeInstallProvider.notifier).install());
      case SetupRuntime.ready:
        if (_step == OnboardingStep.apiKey) _startEngine();
      case SetupRuntime.failed:
        // Only the retry button should restart a failed install.
        break;
    }
  }

  void _startEngine() {
    if (_autoStartDone || !EngineControl.shouldAutoStart(ref.read(localRuntimeProvider).status)) return;
    _autoStartDone = true;
    // Sign-in can still retry explicitly if the warm start was rejected.
    unawaited(EngineControl.ensureStarted(_container).catchError((_) {}));
  }

  OnboardingStep? _resume() {
    final settings = ref.read(settingsProvider);
    return initialOnboardingStep(
      status: ref.read(localRuntimeProvider).status,
      hasApiKey: settings.hasApiKey,
      hasCustomProvider: settings.customProviderIds.isNotEmpty,
      prefs: ref.read(onboardingPrefsProvider),
    );
  }

  Future<OnboardingStep?> _next(OnboardingStep step) async {
    switch (step) {
      case OnboardingStep.welcome:
        await _prefs.markWelcomeSeen();
        if (!mounted) return null;
        return _reviewIntro || !ref.read(onboardingPrefsProvider).officialChannelsSeen
            ? OnboardingStep.officialChannels
            : OnboardingStep.runtime;
      case OnboardingStep.officialChannels:
        await _prefs.markOfficialChannelsSeen();
        if (!mounted) return null;
        final next = _reviewIntro ? OnboardingStep.runtime : _resume();
        if (next == null) ref.read(launchNoticeShownProvider.notifier).set(true);
        return next;
      case OnboardingStep.runtime:
        return OnboardingStep.appearance;
      case OnboardingStep.installing:
        if (ref.read(setupRuntimeProvider) != SetupRuntime.ready) return step;
        _startEngine();
        return _resume();
      case OnboardingStep.appearance:
        return OnboardingStep.aiPersonalization;
      case OnboardingStep.aiPersonalization:
        return OnboardingStep.access;
      case OnboardingStep.access:
        final connected = ref.read(settingsProvider).hasModelAccess || ref.read(onboardingPrefsProvider).keySkipped;
        if (!connected) return OnboardingStep.apiKey;
        return ref.read(setupRuntimeProvider) == SetupRuntime.ready ? null : OnboardingStep.installing;
      case OnboardingStep.apiKey:
        if (ref.read(setupRuntimeProvider) != SetupRuntime.ready) return OnboardingStep.installing;
        _startEngine();
        return null;
    }
  }

  OnboardingStep _previous(OnboardingStep step) => switch (step) {
    OnboardingStep.welcome || OnboardingStep.officialChannels => OnboardingStep.welcome,
    OnboardingStep.runtime => OnboardingStep.officialChannels,
    OnboardingStep.appearance => OnboardingStep.runtime,
    OnboardingStep.aiPersonalization => OnboardingStep.appearance,
    OnboardingStep.access => OnboardingStep.aiPersonalization,
    OnboardingStep.installing || OnboardingStep.apiKey => OnboardingStep.access,
  };

  /// Only one step can commit at a time, including Android Back and late
  /// callbacks from a page that has just been removed.
  Future<void> _navigate(OnboardingStep from, {bool back = false, bool skipped = false}) async {
    if (!mounted || _step != from || _moving) return;
    _moving = true;
    try {
      final next = back ? _previous(from) : await _next(from);
      if (!mounted || next == from) return;
      if (_firstRun) {
        if (back && (from == OnboardingStep.runtime || from == OnboardingStep.officialChannels)) _reviewIntro = true;
        if (!back && from == OnboardingStep.access) _skippedAccess = skipped;
        _returnToSummary = back && next == OnboardingStep.access && !_skippedAccess;
        final checkpoint = switch (next) {
          OnboardingStep.appearance => SetupStep.appearance,
          OnboardingStep.aiPersonalization => SetupStep.aiPersonalization,
          OnboardingStep.access => SetupStep.access,
          OnboardingStep.installing || OnboardingStep.apiKey => SetupStep.connect,
          _ => null,
        };
        if (checkpoint != null || next == null) await _prefs.setSetupStep(checkpoint);
        if (!mounted) return;
        // Do not kick off native work until the consent checkpoint is durable.
        if (from == OnboardingStep.runtime && !back) _prepareRuntime();
        // Native start snapshots phoneStorage before it reports STARTING.
        // Warm up only after the permission step has finished writing grants.
        if (from == OnboardingStep.access && !back && ref.read(setupRuntimeProvider) == SetupRuntime.ready) {
          _startEngine();
        }
        if (next == null) _firstRun = false;
      }
      setState(() => _step = next);
    } finally {
      _moving = false;
    }
  }

  void _maybeAutoStart() {
    if (_autoStartDone) return;
    _autoStartDone = true;
    final settings = ref.read(settingsProvider);
    if (!settings.autoStartLocal) return;
    final status = ref.read(localRuntimeProvider).status;
    // After repeated crashes with automatic safe mode off, the failure card
    // waits for the user instead of starting again.
    if (EngineControl.startsAtLaunch(status)) {
      unawaited(ref.read(localRuntimeProvider.notifier).start());
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final runtime = ref.watch(localRuntimeProvider.select((s) => (status: s.status, loaded: s.loaded)));
    final prefs = ref.watch(onboardingPrefsProvider);
    // Pre-warm the stored UI mode (native / web) alongside settings & runtime
    // so ModeHome does not flash an extra blank AppBackdrop after _Splash.
    final uiModeLoaded = widget.home != null || ref.watch(uiModeProvider.select((m) => m.loaded));
    // The last host comes back while the splash shows, so a phone without
    // the runtime doesn't open on 本机 for a frame before its remote host.
    ref.read(activeHostProvider);

    // "重置运行环境" sends the user back through setup; 「卸载运行环境」
    // (localDeclined) stays home.
    ref.listen(localRuntimeProvider.select((s) => s.status.phase), (prev, next) {
      if (_firstRun && (_step == OnboardingStep.apiKey || _step == OnboardingStep.installing)) {
        if (next == RuntimePhase.installing) _autoStartDone = false;
        if (next == RuntimePhase.installed) _startEngine();
      }
      if (_decided &&
          _step == null &&
          next == RuntimePhase.notInstalled &&
          prev != RuntimePhase.notInstalled &&
          !ref.read(onboardingPrefsProvider).localDeclined) {
        _autoStartDone = false;
        _firstRun = false;
        setState(() => _step = OnboardingStep.installing);
      }
    });
    // Each start of the on-device engine writes the bundled skills (dsh-go-ui,
    // dsh-go-plugin) into its skills folder, while they are still the app's.
    ref.listen(uiSkillAutoInstallProvider, (_, _) {});
    // The rootfs came or went: files read straight from it look again.
    ref.listen(localRuntimeProvider.select((s) => s.status.installedVersion), (prev, next) {
      if (prev != next) ref.invalidate(guestFsProvider);
    });
    final Widget child;
    final pendingStep = _decided
        ? _step
        : (settings.loaded && runtime.loaded && prefs.loaded
              ? initialOnboardingStep(
                  status: runtime.status,
                  hasApiKey: settings.hasApiKey,
                  hasCustomProvider: settings.customProviderIds.isNotEmpty,
                  prefs: prefs,
                )
              : null);
    final waitingUiMode = pendingStep == null && !uiModeLoaded;
    if (!settings.loaded || !runtime.loaded || !prefs.loaded || waitingUiMode) {
      StartupTrace.mark(
        'waiting: settings ${settings.loaded}, engine ${runtime.loaded}, setup ${prefs.loaded}, uiMode $uiModeLoaded',
      );
      child = const _Splash();
    } else {
      if (!_decided) {
        _decided = true;
        _step = pendingStep;
        _firstRun =
            _step != null && !prefs.localDeclined && (prefs.setupStep != null || runtimeStepAsks(runtime.status));
        if (_firstRun) ref.read(localFootprintProvider);
        if (prefs.setupStep != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            if (_step == null) {
              unawaited(_prefs.setSetupStep(null));
            } else if (_firstRun && _step != OnboardingStep.installing) {
              _prepareRuntime();
            }
          });
        }
      }
      if (_step case final step?) {
        child = OnboardingFlow(
          step: step,
          firstRun: _firstRun,
          reviewInstall: prefs.setupStep != null,
          startAtSummary: _returnToSummary,
          onNext: () => unawaited(_navigate(step)),
          onSkipAccess: () => unawaited(_navigate(step, skipped: true)),
          onBack: _firstRun && step != OnboardingStep.welcome ? () => unawaited(_navigate(step, back: true)) : null,
        );
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _maybeAutoStart();
        });
        child = widget.home ?? const ModeHome();
      }
    }
    if (child is! _Splash && !_launchReady) {
      // 启动画面: the first page is up. The launch screen goes once its motion has played its round.
      _launchReady = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        StartupTrace.mark('first page');
        final launch = LaunchController.active.value;
        if (launch == null) return StartupTrace.finished();
        launch.ready();
      });
    }
    return AnimatedSwitcher(
      duration: AppMotion.of(context, AppMotion.page),
      switchInCurve: AppMotion.enter,
      // Never leave an onboarding PopScope active over home or a reset.
      layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
      child: KeyedSubtree(
        key: ValueKey(child is _Splash ? 'splash' : (_step == null ? 'home' : 'onboarding')),
        child: child,
      ),
    );
  }
}

/// Shown for the few hundred ms before settings and runtime status arrive. Same
/// colour as the Android launch window; the mark fades in only if loading is slow.
class _Splash extends StatefulWidget {
  const _Splash();

  @override
  State<_Splash> createState() => _SplashState();
}

/// HarmonyOS finishes a reset as the app opens, before the first status: a
/// reinstall can take a while under the mark.
class _ResetFinishing extends ConsumerWidget {
  const _ResetFinishing();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(operatingSystemProvider) != 'ohos' ||
        ref.watch(localRuntimeProvider.select((s) => s.progress)) == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Text(context.l10n.harmonyResetFinishing, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}

class _SplashState extends State<_Splash> {
  bool _visible = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dshSystemOverlay(Theme.of(context).brightness),
      child: AppBackdrop(
        child: Center(
          child: AnimatedOpacity(
            opacity: _visible ? 1 : 0,
            duration: AppMotion.of(context, AppMotion.slow),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [BrandMark(size: 64, tile: true), _ResetFinishing()],
            ),
          ),
        ),
      ),
    );
  }
}
