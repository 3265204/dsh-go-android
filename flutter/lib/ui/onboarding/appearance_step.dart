import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../feel/feel.dart';
import '../../l10n/l10n.dart';
import '../../performance/performance_state.dart';
import '../../state/core/android_features.dart';
import '../settings/appearance/appearance_page.dart' show PalettePicker, ThemeModePicker;
import '../settings/settings_widgets.dart';
import '../theme/app_icons.dart';
import './onboarding_scaffold.dart';

/// The first-run pickers share their state with Settings. Continuing without
/// changing anything keeps UI sounds off and the launch sound separate.
class AppearanceStepPage extends ConsumerWidget {
  const AppearanceStepPage({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final os = ref.watch(operatingSystemProvider);
    final sounds = os != 'ohos';
    // What the phone is, not how warm it is now: a hot phone eases off by
    // itself and comes back, there is nothing for the person to confirm.
    final lowEnd = ref.watch(performanceProvider.select((s) => s.available && s.loaded && s.tier == DeviceTier.low));
    final mode = ref.watch(performancePrefsProvider.select((p) => p.mode));
    return OnboardingScaffold(
      children: [
        const Spacer(),
        OnboardingHeader(
          icon: AppIcons.theme,
          title: sounds ? l10n.setupAppearanceSoundTitle : l10n.setupAppearanceTitle,
          message: l10n.setupAppearanceMessage,
        ),
        const SizedBox(height: 28),
        SettingsSection(
          key: const ValueKey('setup-appearance-card'),
          margin: EdgeInsets.zero,
          children: [
            const ThemeModePicker(),
            // The page's column measures intrinsic heights; the palette's
            // own layout can't answer, so it gets its height here.
            SizedBox(height: PalettePicker.heightFor(context), child: const PalettePicker(custom: false)),
          ],
        ),
        if (sounds || lowEnd) ...[
          const SizedBox(height: 12),
          SettingsSection(
            margin: EdgeInsets.zero,
            children: [
              if (sounds)
                ValueListenableBuilder(
                  valueListenable: Feel.prefs,
                  builder: (context, feel, _) => SettingsSwitchTile(
                    key: const ValueKey('setup-ui-sounds'),
                    title: l10n.feelSounds,
                    subtitle: os == 'ios' ? l10n.setupSoundsHintIos : l10n.setupSoundsHint,
                    value: feel.sounds,
                    playSound: false,
                    onChanged: (on) => unawaited(Feel.set(feel.copyWith(sounds: on))),
                  ),
                ),
              if (lowEnd)
                SettingsSwitchTile(
                  key: const ValueKey('setup-light-mode'),
                  title: l10n.setupLightMode,
                  subtitle: l10n.performanceLightHint,
                  // 自动 on a low-end phone is light.
                  value: mode != PerformanceMode.full,
                  onChanged: (on) => unawaited(
                    ref
                        .read(performancePrefsProvider.notifier)
                        .setMode(on ? PerformanceMode.light : PerformanceMode.full),
                  ),
                ),
            ],
          ),
        ],
        const Spacer(flex: 2),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: onDone,
          child: Text(l10n.commonContinue, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}
