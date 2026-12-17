import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/core/android_features.dart';
import '../../state/plugins/ask_ai.dart' show askAiAvailableProvider;
import '../../state/session/sessions_state.dart';
import '../../state/settings/settings_state.dart';
import '../common/ask_ai.dart';
import '../common/search_capsule.dart';
import '../engine_settings/engine_settings_hub.dart';
import '../engine_settings/web_search_page.dart';
import '../features/permission_page.dart';
import '../phone/phone_control_screen.dart';
import '../phone/system_actions_page.dart';
import '../plugins/plugins_screen.dart';
import '../plugins/seats/plugin_settings_tiles.dart';
import '../plugins/seats/seat_probe.dart';
import '../providers/providers_page.dart';
import '../shell/brand_mark.dart';
import '../shell/page_frame.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import './about_page.dart';
import './appearance/appearance_page.dart';
import './background_guide_page.dart';
import './diagnostics_page.dart';
import './interface_page.dart';
import './language_tile.dart';
import './media_settings_page.dart';
import './notification_settings.dart';
import './performance_page.dart';
import './personalization_page.dart';
import './privacy_page.dart';
import './search/settings_search_page.dart';
import './settings_overview.dart';
import './settings_widgets.dart';
import './system_access_page.dart';

/// One hue per group on the hub: rows of a group share it.
abstract final class SettingsHues {
  static const ai = 0;
  static const abilities = 4;
  static const appearance = 1;
  static const general = 5;
  static const hosts = 6;
  static const help = 7;
}

/// Search and account status precede the six settings groups.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _push(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final foldTurns = ref.watch(settingsProvider.select((s) => s.foldCompletedTurns));
    final colors = DshColors.of(context);
    final notifier = ref.read(settingsProvider.notifier);
    final android = ref.watch(androidSystemFeaturesProvider);
    final ios = ref.watch(operatingSystemProvider) == 'ios';
    final plugins = pluginSettingsTiles(ref, tint: SettingsHues.abilities);
    final page = AppPage(
      title: l10n.commonSettings,
      slivers: [
        SliverList.list(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(SettingsMetrics.inset, 0, SettingsMetrics.inset, 12),
              child: SearchCapsuleButton(
                key: const ValueKey('settings-search'),
                hint: l10n.searchSettingsHint,
                onTap: () => Navigator.of(context).push(SettingsSearchPage.route()),
              ),
            ),
            const SettingsOverview(),
          ],
        ),
        SettingsSection.sliver(
          title: l10n.hubGroupAi,
          children: [
            SettingsTile(
              icon: AppIcons.providers,
              tint: SettingsHues.ai,
              spot: SettingsIndex.entry(SettingsPageId.models),
              onTap: () => _push(context, const ProvidersPage()),
            ),
            SettingsTile(
              icon: AppIcons.permissions,
              tint: SettingsHues.ai,
              spot: SettingsIndex.entry(SettingsPageId.permission),
              subtitle: l10n.featuresPermissionsSubtitle,
              onTap: () => _push(context, PermissionPage(sessionId: ref.read(currentSessionProvider))),
            ),
            SettingsTile(
              icon: AppIcons.profile,
              tint: SettingsHues.ai,
              spot: SettingsIndex.entry(SettingsPageId.personalization),
              onTap: () => _push(context, const PersonalizationPage()),
            ),
          ],
        ),
        SettingsSection.sliver(
          title: l10n.hubGroupCapabilities,
          retainRows: plugins.isEmpty,
          children: [
            if (android || ios)
              SettingsTile(
                icon: AppIcons.phoneControl,
                tint: SettingsHues.abilities,
                spot: SettingsIndex.entry(SettingsPageId.phone),
                onTap: () => _push(context, const PhoneControlScreen()),
              )
            else
              SettingsTile(
                icon: AppIcons.phoneControl,
                tint: SettingsHues.abilities,
                spot: SettingsIndex.entry(SettingsPageId.systemActions),
                onTap: () => _push(context, const SystemActionsPage()),
              ),
            SettingsTile(
              icon: AppIcons.webSearch,
              tint: SettingsHues.abilities,
              spot: SettingsIndex.entry(SettingsPageId.webSearch),
              onTap: () => _push(context, const WebSearchSettingsPage()),
            ),
            SettingsTile(
              icon: AppIcons.generateMedia,
              tint: SettingsHues.abilities,
              spot: SettingsIndex.entry(SettingsPageId.media),
              onTap: () => _push(context, const MediaSettingsPage()),
            ),
            SettingsTile(
              icon: AppIcons.plugin,
              tint: SettingsHues.abilities,
              spot: SettingsIndex.entry(SettingsPageId.plugins),
              onTap: () => _push(context, const PluginsScreen()),
            ),
            // The plugins' own settings sections, when the host has any.
            ...plugins,
          ],
        ),
        SettingsSection.sliver(
          title: l10n.hubGroupGeneral,
          children: [
            SettingsTile(
              icon: AppIcons.systemAccess,
              tint: SettingsHues.general,
              spot: SettingsIndex.entry(SettingsPageId.systemAccess),
              subtitle: android ? l10n.hubSettingsSystemAccessHint : null,
              onTap: () => _push(context, const SystemAccessPage()),
            ),
            const NotificationSettingsTile(tint: SettingsHues.general),
            SettingsTile(
              icon: AppIcons.privacy,
              tint: SettingsHues.general,
              spot: SettingsIndex.entry(SettingsPageId.privacy),
              onTap: () => _push(context, const PrivacyPage()),
            ),
          ],
        ),
        SettingsSection.sliver(
          title: l10n.hubSettingsAppearance,
          children: [
            const AppearanceEntryTile(tint: SettingsHues.appearance),
            SettingsSwitchTile(
              icon: AppIcons.foldTurns,
              tint: SettingsHues.appearance,
              spot: Spots.foldTurns,
              value: foldTurns,
              onChanged: (v) => unawaited(notifier.setFoldCompletedTurns(v)),
            ),
            SettingsTile(
              icon: AppIcons.swap,
              tint: SettingsHues.appearance,
              spot: SettingsIndex.entry(SettingsPageId.interface),
              onTap: () => _push(context, const InterfacePage()),
            ),
            const LanguageSettingsTile(tint: SettingsHues.appearance),
          ],
        ),
        SettingsSection.sliver(
          title: l10n.hubGroupHosts,
          children: [
            SettingsTile(
              icon: AppIcons.keepAlive,
              tint: SettingsHues.hosts,
              spot: SettingsIndex.entry(SettingsPageId.background),
              onTap: () => _push(context, const BackgroundGuidePage()),
            ),
            const PerformanceSettingsTile(tint: SettingsHues.hosts),
            SettingsTile(
              icon: AppIcons.engine,
              tint: SettingsHues.hosts,
              spot: SettingsIndex.entry(SettingsPageId.engineParams),
              onTap: () => _push(context, const EngineSettingsHubPage()),
            ),
          ],
        ),
        SettingsSection.sliver(
          title: l10n.hubGroupHelp,
          children: [
            if (ref.watch(askAiAvailableProvider))
              SettingsTile(
                icon: AppIcons.askAi,
                tint: SettingsHues.help,
                spot: Spots.askAi,
                subtitle: l10n.hubSettingsHelpHint,
                onTap: () => unawaited(askAi(context, AskAiTopic.overview)),
              ),
            SettingsTile(
              icon: AppIcons.diagnostics,
              tint: SettingsHues.help,
              spot: SettingsIndex.entry(SettingsPageId.diagnostics),
              onTap: () => _push(context, const DiagnosticsPage()),
            ),
            SettingsTile(
              icon: AppIcons.info,
              tint: SettingsHues.help,
              spot: SettingsIndex.entry(SettingsPageId.about),
              onTap: () => _push(context, const AboutPage()),
            ),
          ],
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Center(
              child: RepaintBoundary(child: BrandMark(size: 18, color: colors.textDisabled)),
            ),
          ),
        ),
      ],
    );
    // Reads which plugins sit where when the engine hasn't said yet; outside
    // the list, so it is built at once and never part of its layout.
    return Stack(
      fit: StackFit.expand,
      children: [
        page,
        const Positioned(left: 0, top: 0, child: SeatProbe()),
      ],
    );
  }
}
