import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/phone/access_state.dart';
import '../../state/core/android_features.dart';
import '../../state/phone/phone_state.dart';
import '../../state/phone/system_actions_state.dart';
import '../common/risk_notice.dart';
import '../onboarding/onboarding_scaffold.dart';
import '../phone/phone_disclosure_sheet.dart';
import '../settings/settings_widgets.dart';
import '../theme/app_icons.dart';
import './access_widgets.dart';
import './phone_mode_sheet.dart';

// No permissions are requested before the user selects a feature and continues.

/// Picking 手机操控 shows its disclosure and then asks how it confirms
/// (关键步骤先问我 / 全程自动), and 读写手机里的文件 what AI may then do, right
/// there, the way their switches in settings do; declining either leaves the
/// box empty. HarmonyOS lists fewer ([accessFeaturesFor]); its 系统操作 shows the
/// same disclosure, with no 确认方式 to choose (it follows the permission page).
class AccessPickPage extends ConsumerStatefulWidget {
  const AccessPickPage({super.key, required this.onPicked, required this.onSkip});

  /// The features, and 手机操控's 确认方式 when it is among them.
  final void Function(Set<AccessFeature> features, PhoneConfirmMode? phoneMode) onPicked;
  final VoidCallback onSkip;

  @override
  ConsumerState<AccessPickPage> createState() => _AccessPickPageState();
}

class _AccessPickPageState extends ConsumerState<AccessPickPage> {
  final _picked = <AccessFeature>{};
  bool _asking = false;

  /// 手机操控's 确认方式, chosen right after its disclosure.
  PhoneConfirmMode? _phoneMode;

  Future<void> _toggle(AccessFeature feature) async {
    if (_asking) return;
    if (_picked.contains(feature)) {
      if (feature == AccessFeature.phone) _phoneMode = null;
      return setState(() => _picked.remove(feature));
    }
    _asking = true;
    try {
      final bool ok;
      if (feature == AccessFeature.phone) {
        ok = await _phoneDisclosure() && await _chooseMode();
        if (ok && mounted && !ref.read(phoneProvider).disclosureAccepted) {
          await ref.read(phoneProvider.notifier).acceptDisclosure();
        }
      } else if (feature == AccessFeature.systemActions) {
        ok = await _systemActionsDisclosure();
      } else if (feature == AccessFeature.files) {
        ok = await confirmRisk(context, RiskNotices.phoneFilesFirstRun, onboarding: true);
      } else {
        ok = true;
      }
      if (ok && mounted) setState(() => _picked.add(feature));
    } finally {
      _asking = false;
    }
  }

  Future<bool> _phoneDisclosure() async {
    if (ref.read(phoneProvider).disclosureAccepted) return true;
    return showPhoneDisclosure(context, onboarding: true);
  }

  Future<bool> _systemActionsDisclosure() async {
    if (ref.read(systemActionsProvider).disclosureAccepted) return true;
    if (!await showPhoneDisclosure(context, harmony: true, onboarding: true)) return false;
    await ref.read(systemActionsProvider.notifier).acceptDisclosure();
    return true;
  }

  /// 关键步骤先问我 / 全程自动, every time 手机操控 is picked: closed without
  /// one, the box stays empty.
  Future<bool> _chooseMode() async {
    if (!mounted) return false;
    final mode = await showPhoneModeSheet(context);
    if (mode == null) return false;
    _phoneMode = mode;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final os = ref.watch(operatingSystemProvider);
    return OnboardingScaffold(
      children: [
        const Spacer(),
        OnboardingHeader(icon: AppIcons.systemAccess, title: l10n.accessPickTitle, message: l10n.accessPickMessage),
        const SizedBox(height: 28),
        SettingsSection(
          key: const ValueKey('access-pick-card'),
          margin: EdgeInsets.zero,
          children: [
            for (final feature in accessFeaturesFor(os))
              AccessFeatureRow(
                feature: feature,
                selected: _picked.contains(feature),
                onTap: () => unawaited(_toggle(feature)),
              ),
          ],
        ),
        const Spacer(flex: 2),
        const SizedBox(height: 24),
        AccessActions(
          primary: l10n.accessPickConfirm,
          onPrimary: _picked.isEmpty
              ? null
              : () => widget.onPicked({..._picked}, _picked.contains(AccessFeature.phone) ? _phoneMode : null),
          secondary: [(l10n.accessSkip, widget.onSkip)],
        ),
      ],
    );
  }
}
