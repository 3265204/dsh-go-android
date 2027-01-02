import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../settings/ai_personalization_section.dart';
import '../theme/app_icons.dart';
import 'onboarding_button.dart';
import 'onboarding_scaffold.dart';

class AiPersonalizationStep extends StatelessWidget {
  const AiPersonalizationStep({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return OnboardingScaffold(
      actions: OnboardingActions(
        primary: onboardingButton(label: l10n.commonContinue, onPressed: onDone),
      ),
      fillHeight: false,
      children: [
        OnboardingHeader(
          icon: AppIcons.askAi,
          title: l10n.aiPersonalizationTitle,
          message: l10n.setupAiPersonalizationHint,
        ),
        const SizedBox(height: 24),
        const AiPersonalizationSection(onboarding: true),
      ],
    );
  }
}
