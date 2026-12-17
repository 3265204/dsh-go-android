import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/phone/phone_state.dart';
import '../../feel/feel.dart';
import '../common/app_dialog.dart';
import '../common/app_sheet.dart';
import '../common/list_page_row.dart';
import '../common/risk_notice.dart';
import '../features/feature_kit.dart';
import '../shell/page_frame.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import './phone_widgets.dart';
import './app_rule_picker.dart';

extension AppRuleText on AppRule {
  String get label => switch (this) {
    AppRule.deny => appL10n.phoneAppRuleDeny,
    AppRule.confirmEachStep => appL10n.phoneAppRuleConfirm,
    AppRule.normal => appL10n.phoneAppRuleNormal,
  };

  String get detail => switch (this) {
    AppRule.deny => appL10n.phoneAppRuleDenyHint,
    AppRule.confirmEachStep => appL10n.phoneAppRuleConfirmHint,
    AppRule.normal => appL10n.phoneAppRuleNormalHint,
  };

  IconData get icon => switch (this) {
    AppRule.deny => AppIcons.blocked,
    AppRule.confirmEachStep => AppIcons.askFirst,
    AppRule.normal => AppIcons.allowed,
  };

  /// Higher is looser.
  int get looseness => index;
}

/// One editor for shipped defaults, user restrictions and older exemptions.
class PhoneAppRulesPage extends ConsumerStatefulWidget {
  const PhoneAppRulesPage({super.key});

  @override
  ConsumerState<PhoneAppRulesPage> createState() => _PhoneAppRulesPageState();
}

class _PhoneAppRulesPageState extends ConsumerState<PhoneAppRulesPage> {
  bool _showDefaults = false;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final policies = ref.watch(phoneProvider.select((s) => s.policies));
    return AppPage.list(
      title: l10n.phoneAppRulesTitle,
      subtitle: Text(l10n.phoneAppRulesSubtitle),
      children: policies == null
          ? [
              EmptyView(
                icon: AppIcons.appRules,
                title: l10n.phoneAppRulesUnavailable,
                message: l10n.phoneTryLater,
                padding: const EdgeInsets.fromLTRB(32, 40, 32, 24),
              ),
            ]
          : _rules(policies),
    );
  }

  List<Widget> _rules(PhonePolicies policies) {
    final l10n = context.l10n;
    final custom = <String>[];
    final blocked = <String>[];
    final confirm = <String>[];
    for (final pkg in {
      ...policies.denyPackages,
      ...policies.confirmEveryWritePackages,
      ...policies.defaultDeny,
      ...policies.defaultConfirm,
    }) {
      final rule = policies.ruleFor(pkg);
      if (policies.defaultRuleFor(pkg) != rule) {
        custom.add(pkg);
      } else if (rule == AppRule.deny) {
        blocked.add(pkg);
      } else {
        confirm.add(pkg);
      }
    }
    Widget row(String pkg) {
      final rule = policies.ruleFor(pkg);
      final label = policies.labelFor(pkg);
      final original = policies.defaultRuleFor(pkg);
      return ListPageRow(
        key: ValueKey('rule-$pkg'),
        icon: rule.icon,
        iconColor: rule == AppRule.deny ? DshColors.of(context).danger : null,
        title: label,
        subtitle: [
          rule.label,
          if (original != null && original != rule && original != AppRule.normal)
            l10n.phoneAppRuleDefault(original.label),
          if (label != pkg) pkg,
        ].join(l10n.phoneListSeparator),
        subtitleMaxLines: 3,
        onTap: _saving ? null : () => _edit(pkg, label),
      );
    }

    const gap = SizedBox(height: 20);
    return [
      ListPageCard(
        children: [
          ListPageRow(
            key: const ValueKey('app-rules-add'),
            icon: AppIcons.add,
            iconColor: Theme.of(context).colorScheme.primary,
            title: l10n.phoneAppRulesAdd,
            subtitle: l10n.phoneAppRulesAddHint,
            subtitleMaxLines: 3,
            onTap: _saving ? null : _add,
          ),
        ],
      ),
      if (custom.isNotEmpty) ...[
        gap,
        ListPageCard(title: l10n.phoneAppRulesChanged, children: custom.map(row).toList()),
      ],
      if (blocked.isNotEmpty || confirm.isNotEmpty) ...[
        gap,
        ListPageCard(
          title: l10n.phoneAppRulesDefaults,
          children: [
            ...confirm.map(row),
            if (blocked.isNotEmpty)
              ListPageRow(
                key: const ValueKey('app-rules-defaults'),
                icon: AppIcons.blocked,
                title: l10n.phoneAppRulesDefaultDeny,
                subtitle: l10n.phoneAppRulesDefaultDenyHint,
                subtitleMaxLines: 3,
                trailing: Icon(_showDefaults ? AppIcons.collapse : AppIcons.expand),
                onTap: () => setState(() => _showDefaults = !_showDefaults),
              ),
          ],
        ),
        if (_showDefaults) ...blocked.map(row),
      ],
      if (policies.alwaysAllowPackages.isNotEmpty) ...[
        gap,
        ListPageCard(
          children: [
            ListPageRow(
              icon: AppIcons.history,
              title: l10n.phoneAlwaysAllowTitle,
              subtitle: l10n.phoneAlwaysAllowSwitchHint,
              subtitleMaxLines: 6,
              trailing: Switch(
                key: const ValueKey('always-allow-switch'),
                value: policies.alwaysAllowEnabled,
                onChanged: feelToggle(_saving ? null : _toggleLegacy),
              ),
            ),
            for (final pkg in policies.alwaysAllowPackages)
              ListPageRow(
                key: ValueKey('always-allow-$pkg'),
                title: policies.labelFor(pkg),
                subtitle: policies.ruleFor(pkg) == AppRule.normal ? pkg : policies.ruleFor(pkg).label,
                trailing: TextButton(
                  onPressed: _saving ? null : () => _removeLegacy(pkg),
                  child: Text(l10n.phoneAlwaysAllowRemove),
                ),
              ),
          ],
        ),
      ],
      PageFootnote(l10n.phoneSensitiveActionsNote),
    ];
  }

  Future<void> _add() async {
    final result = await showAppSheet<MapEntry<String, String>>(
      context,
      isScrollControlled: true,
      waitUntilClosed: true,
      builder: (_) => const AppRulePicker(),
    );
    if (mounted && result != null) await _edit(result.key, result.value);
  }

  PhonePolicies? get _policies => ref.read(phoneProvider).policies;

  Future<void> _edit(String pkg, String label) async {
    final current = _policies?.ruleFor(pkg);
    if (current == null) return;
    final next = await showAppSheet<AppRule>(
      context,
      isScrollControlled: true,
      waitUntilClosed: true,
      builder: (sheet) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SheetHeader(label),
              SheetGroup(
                children: [
                  for (final rule in AppRule.values)
                    ListPageRow(
                      key: ValueKey('set-rule-${rule.name}'),
                      icon: rule.icon,
                      title: rule.label,
                      titleMaxLines: 2,
                      subtitle: rule.detail,
                      subtitleMaxLines: 5,
                      chevron: false,
                      trailing: rule == current
                          ? Icon(AppIcons.selected, size: 22, color: Theme.of(sheet).colorScheme.primary)
                          : const SizedBox.square(dimension: 22),
                      onTap: () => Navigator.pop(sheet, rule),
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
    if (!mounted || next == null || next == current) return;
    if (next.looseness > current.looseness) {
      final ok = await confirmRisk(context, RiskNotices.appRule(label, fromDeny: current == AppRule.deny));
      if (!mounted || !ok) return;
    }
    if (_policies?.ruleFor(pkg) != current) return;
    await _save(() => ref.read(phoneProvider.notifier).setRule(pkg, next, label: label));
  }

  Future<void> _toggleLegacy(bool enabled) async {
    if (enabled) {
      final confirmed = await showAppDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          scrollable: true,
          content: Text(context.l10n.phoneAlwaysAllowWarning),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(context.l10n.commonCancel)),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(context.l10n.phoneAlwaysAllowConfirm),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    final p = _policies;
    if (p != null) {
      await _save(
        () => ref.read(phoneProvider.notifier).setAlwaysAllow(enabled: enabled, packages: p.alwaysAllowPackages),
      );
    }
  }

  Future<void> _removeLegacy(String pkg) async {
    final p = _policies;
    if (p == null) return;
    final kept = [...p.alwaysAllowPackages]..remove(pkg);
    await _save(
      () => ref
          .read(phoneProvider.notifier)
          .setAlwaysAllow(enabled: p.alwaysAllowEnabled && kept.isNotEmpty, packages: kept),
    );
  }

  Future<void> _save(Future<bool> Function() write) async {
    if (_saving) return;
    setState(() => _saving = true);
    final ok = await write();
    if (!mounted) return;
    setState(() => _saving = false);
    if (!ok) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.phoneAppRulesSaveFailed)));
  }
}
