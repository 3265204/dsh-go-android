import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../runtime/runtime_state.dart';
import '../../state/account/account_state.dart';
import '../../state/account/app_info.dart';
import '../../state/account/balance_state.dart';
import '../../state/settings/settings_state.dart';
import '../account/account_page.dart';
import '../account/account_widgets.dart';
import '../chat/balance_widgets.dart' show formatMoney;
import '../common/status_chip.dart';
import '../engine/engine_screen.dart';
import '../engine/engine_status.dart';
import '../onboarding/api_key_page.dart' show maskApiKey;
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import './migration_guide_tile.dart';
import './settings_widgets.dart';

/// Account and local engine have independent tap targets.
class SettingsOverview extends ConsumerStatefulWidget {
  const SettingsOverview({super.key});

  @override
  ConsumerState<SettingsOverview> createState() => _SettingsOverviewState();
}

class _SettingsOverviewState extends ConsumerState<SettingsOverview> {
  @override
  void initState() {
    super.initState();
    // Opening settings counts as "open": refresh the balance (throttled).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(balanceProvider.notifier).refresh();
    });
  }

  void _push(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final account = ref.watch(accountProvider);
    final apiKey = ref.watch(settingsProvider.select((s) => s.apiKey));
    final balance = ref.watch(balanceProvider);
    final wallets = ref.watch(accountWalletBalanceProvider);
    // Runtime notices and internal status updates don't change either row.
    final engine = ref.watch(
      localRuntimeProvider.select((runtime) {
        final view = EngineStatusView.of(runtime);
        return (label: view.label, tone: view.tone, version: runtime.status.dshVersion);
      }),
    );
    final colors = DshColors.of(context);

    // The account's wallets when signed in; otherwise the key's balance.
    final money = account.signedIn && wallets != null ? balanceFromAccount(wallets) : balance.balance;
    final low = !account.signedIn && balance.isLow;
    final balanceLine = money == null
        ? null
        : low
        ? l10n.hubSettingsBalanceLow(formatMoney(money))
        : l10n.hubSettingsBalance(formatMoney(money));

    final String title;
    final String subtitle;
    var warn = false;
    var mono = false;
    switch (account.phase) {
      case AccountPhase.signedIn:
        title = account.profile?.displayName ?? l10n.hubSettingsAccount;
        subtitle = balanceLine ?? account.profile?.contact ?? l10n.commonSignedIn;
      case AccountPhase.signingIn:
        title = l10n.hubSettingsAccount;
        subtitle = l10n.hubSettingsSigningIn;
      case _ when apiKey.trim().isNotEmpty:
        title = l10n.hubSettingsApiKey;
        if (balance.status == BalanceStatus.invalidKey) {
          subtitle = l10n.hubSettingsInvalidKey;
          warn = true;
        } else {
          subtitle = balanceLine ?? maskApiKey(apiKey);
          mono = balanceLine == null;
          warn = low;
        }
      case AccountPhase.unsupported:
        title = l10n.hubSettingsNoApiKey;
        subtitle = l10n.hubSettingsApiKeyHint;
      case AccountPhase.signedOut || AccountPhase.unknown:
        title = l10n.hubSettingsSignInAccount;
        subtitle = l10n.hubSettingsOrApiKey;
    }
    final dsh = engine.version;
    void openAccount() => _push(const AccountPage());
    final overview = SettingsSection(
      children: [
        Semantics(
          button: true,
          label: l10n.hubSettingsAccountSemantics(title, subtitle),
          excludeSemantics: true,
          onTap: openAccount,
          child: SettingsTile(
            spot: SettingsIndex.entry(SettingsPageId.account),
            leading: account.signedIn
                ? AccountAvatar(profile: account.profile, size: SettingsMetrics.icon)
                : const SettingsIcon(AppIcons.apiKey),
            title: title,
            titleMaxLines: account.signedIn ? 1 : null,
            subtitle: subtitle,
            subtitleStyle: mono
                ? AppType.monoLabel(color: Theme.of(context).colorScheme.onSurfaceVariant).copyWith(fontSize: 13)
                : warn
                ? TextStyle(color: colors.warning)
                : null,
            onTap: openAccount,
          ),
        ),
        SettingsTile(
          leading: AnimatedStatusDot(tone: engine.tone),
          spot: SettingsIndex.entry(SettingsPageId.engine),
          subtitle: [engine.label, if (dsh != null) 'DSH $dsh'].join(l10n.viewListSeparator),
          onTap: () => _push(const EngineScreen()),
        ),
      ],
    );
    if (!AppInfo.legacy) return overview;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [const MigrationGuideTile(primary: true), overview],
    );
  }
}
