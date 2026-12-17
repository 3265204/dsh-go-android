import 'package:material_ui/material_ui.dart';

import '../common/step_transition.dart';
import 'access_step.dart';
import 'ai_personalization_step.dart';
import 'appearance_step.dart';
import 'connect_page.dart';
import 'local_install.dart';
import 'official_channels_page.dart';
import 'onboarding_scaffold.dart';
import 'runtime_setup_page.dart';
import 'welcome_page.dart';

enum OnboardingStep { welcome, officialChannels, runtime, appearance, aiPersonalization, access, installing, apiKey }

/// The gate owns the current step. No page is built before the gate enters it.
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({
    super.key,
    required this.step,
    required this.onNext,
    this.onBack,
    this.onSkipAccess,
    this.firstRun = false,
    this.reviewInstall = false,
    this.startAtSummary = false,
  });

  final OnboardingStep step;
  final VoidCallback onNext;
  final VoidCallback? onBack;
  final VoidCallback? onSkipAccess;
  final bool firstRun;
  final bool reviewInstall;
  final bool startAtSummary;

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  late DateTime _since = DateTime.now();

  @override
  void didUpdateWidget(OnboardingFlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.step != widget.step) {
      _since = DateTime.now();
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.step;
    final back = widget.onBack;
    final next = widget.onNext;
    final Widget page = switch (step) {
      OnboardingStep.welcome => WelcomePage(onStart: next),
      OnboardingStep.officialChannels => OfficialChannelsPage(onContinue: next),
      OnboardingStep.runtime => LocalInstallConfirmation(onInstall: next, firstRun: true, review: widget.reviewInstall),
      OnboardingStep.installing => RuntimeSetupPage(onDone: next),
      OnboardingStep.appearance => AppearanceStepPage(onDone: next),
      OnboardingStep.aiPersonalization => AiPersonalizationStep(onDone: next),
      OnboardingStep.access => AccessStepPage(
        onDone: next,
        onBack: back,
        onSkip: widget.onSkipAccess,
        startAtSummary: widget.startAtSummary,
      ),
      OnboardingStep.apiKey => ConnectPage(onDone: next, onBack: back, firstRun: widget.firstRun),
    };
    // Upgrades and standalone sign-in use the page's own frame and back key.
    if (!widget.firstRun) return page;
    final number = switch (step) {
      OnboardingStep.welcome || OnboardingStep.officialChannels => 0,
      OnboardingStep.runtime => 1,
      OnboardingStep.appearance => 2,
      OnboardingStep.aiPersonalization => 3,
      OnboardingStep.access => 4,
      OnboardingStep.installing || OnboardingStep.apiKey => 5,
    };
    // Permission review and sign-in own their own PopScope for nested pages.
    final ownsBack = step == OnboardingStep.access || step == OnboardingStep.apiKey;
    return OnboardingProgress(
      step: number,
      steps: 5,
      since: _since,
      child: OnboardingChrome(
        showProgress: number != 0,
        showBack: back != null,
        child: AppStepTransition(
          step: step.index,
          child: ownsBack || back == null
              ? page
              : PopScope<void>(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, _) {
                    if (!didPop) back();
                  },
                  child: page,
                ),
        ),
      ),
    );
  }
}
