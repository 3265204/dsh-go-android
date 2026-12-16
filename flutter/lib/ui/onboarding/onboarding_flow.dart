import 'package:material_ui/material_ui.dart';

import './access_step.dart';
import './appearance_step.dart';
import './connect_page.dart';
import './local_install.dart';
import './official_channels_page.dart';
import './onboarding_scaffold.dart';
import './runtime_setup_page.dart';

import './welcome_page.dart';

/// During the first local install, preferences and Android permissions are
/// configured alongside the unpack. Upgrades only show installation progress.
enum OnboardingStep { welcome, officialChannels, runtime, appearance, access, apiKey, finishing }

/// Moves between the first-run pages. The step itself is owned by the root
/// gate, which also decides where a returning user resumes.
///
/// The welcome, official-channels and finishing pages stand alone; first run's
/// steps between show a thin step bar at the top ([OnboardingProgress]) and,
/// beside an unpack, its capsule at the bottom. An upgrade, a reset or the key
/// on its own is a page or two, not a numbered flow: no bar.
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({
    super.key,
    required this.step,
    required this.onWelcomeDone,
    required this.onOfficialChannelsDone,
    required this.onRuntimeDone,
    required this.onKeyDone,
    this.onLocal,
    this.onAppearanceDone,
    this.onAccessDone,
    this.onFinished,
    this.beside = false,
  });

  final OnboardingStep step;
  final VoidCallback onWelcomeDone;
  final VoidCallback onOfficialChannelsDone;
  final VoidCallback onRuntimeDone;
  final VoidCallback onKeyDone;

  /// Non-null for a fresh install. A repair or upgrade only shows progress.
  final VoidCallback? onLocal;

  final VoidCallback? onAppearanceDone;

  /// Past 想让 DSH Go 帮你做哪些事 (picked and walked, or skipped).
  final VoidCallback? onAccessDone;

  /// The unpack [OnboardingStep.finishing] waited for is done.
  final VoidCallback? onFinished;

  /// The steps run beside an unpack (first run on this phone).
  final bool beside;

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  late DateTime _since = DateTime.now();

  @override
  void didUpdateWidget(OnboardingFlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.step != widget.step) _since = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.step;
    final Widget page = switch (step) {
      OnboardingStep.welcome => WelcomePage(onStart: widget.onWelcomeDone),
      OnboardingStep.officialChannels => OfficialChannelsPage(onContinue: widget.onOfficialChannelsDone),
      OnboardingStep.runtime => switch (widget.onLocal) {
        final start? => LocalInstallConfirmation(onInstall: start, firstRun: true),
        null => RuntimeSetupPage(onDone: widget.onRuntimeDone),
      },
      OnboardingStep.appearance => AppearanceStepPage(onDone: widget.onAppearanceDone ?? () {}),
      OnboardingStep.access => AccessStepPage(onDone: widget.onAccessDone ?? () {}),
      OnboardingStep.apiKey => ConnectPage(onDone: widget.onKeyDone),
      OnboardingStep.finishing => RuntimeSetupPage(
        onDone: widget.onFinished ?? widget.onRuntimeDone,
        waiting: true,
      ),
    };
    final steps = widget.onLocal != null || widget.beside
        ? const [OnboardingStep.runtime, OnboardingStep.appearance, OnboardingStep.access, OnboardingStep.apiKey]
        : const <OnboardingStep>[];
    final index = steps.indexOf(step);
    final keyed = KeyedSubtree(key: ValueKey(step), child: page);
    // The whole first-run flow keeps one frame alive: the backdrop stays, and
    // on numbered steps the step bar and setup capsule stay put while only the
    // page body shares the axis.
    return OnboardingProgress(
      step: index < 0 ? 0 : index + 1,
      steps: steps.length,
      since: _since,
      runtime: index >= 0 && widget.beside && step != OnboardingStep.runtime,
      child: OnboardingChrome(
        showProgress: index >= 0,
        child: OnboardingSwitcher(child: keyed),
      ),
    );
  }
}
