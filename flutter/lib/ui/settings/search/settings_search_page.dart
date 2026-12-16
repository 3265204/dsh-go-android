import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n.dart';
import '../../../performance/performance_state.dart';
import '../../../state/core/android_features.dart';
import '../../../state/plugins/ask_ai.dart' show askAiAvailableProvider;
import '../../../state/engine/engine_settings_state.dart';
import '../../../state/engine/hosts_state.dart';
import '../../../state/phone/phone_state.dart';
import '../../../state/plugin_config/plugin_config_state.dart';
import '../../../state/plugins/plugins_state.dart';
import '../../../state/session/sessions_state.dart';

import '../../common/ask_ai.dart';
import '../../common/capsule_chip.dart';
import '../../common/search_capsule.dart';
import '../../features/all_features_page.dart' show dshWebOpenerProvider;
import '../../features/feature_catalog.dart';
import '../../engine_settings/engine_settings_page.dart' show isPluginForm, namespaceTitle;
import '../../features/feature_widgets.dart' show FeatureMessage;
import '../../plugins/config/plugin_config_entries.dart';
import '../../shell/page_frame.dart';
import '../../theme/app_icons.dart';
import '../index/settings_pages.dart';
import '../settings_widgets.dart' show SettingsMetrics, SettingsSection, SettingsTile;
import './recent_searches.dart';
import './settings_search.dart';

// 搜索设置: the field on top; before typing, a few common words and the last
// searches; then results in two groups (设置, 功能), each a title and the way
// there; with none, 「问 AI」 with the question as typed. A result opens its
// page straight over this one — back comes here — with the row lit.

/// Why [condition] keeps an entry from showing right now; null when it shows.
String? unavailableReason(WidgetRef ref, SpotCondition? condition, L10n l10n) {
  final met = switch (condition) {
    null => true,
    SpotCondition.localHost => ref.watch(activeHostProvider).isLocal,
    SpotCondition.phoneControlOn => ref.watch(phoneProvider.select((s) => !s.loaded || s.status.enabled)),
    SpotCondition.nativeUi => ref.watch(askAiAvailableProvider),
    SpotCondition.openChat => ref.watch(currentSessionProvider) != null,
    SpotCondition.communityShown => false,
    SpotCondition.animationsOn =>
      !ref.watch(performanceDefaultsProvider.select((d) => d.reduceMotion)) &&
          !WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations,
    // Unknown until the host answers; the page says so itself.
    SpotCondition.engineField => true,
  };
  return met ? null : condition!.label(l10n);
}

class SettingsSearchPage extends ConsumerStatefulWidget {
  const SettingsSearchPage({super.key});

  static Route<void> route() => MaterialPageRoute<void>(builder: (_) => const SettingsSearchPage());

  /// The few words offered before anything is typed.
  static List<String> suggestions(L10n l10n) => [
    l10n.searchSuggestDark,
    l10n.searchSuggestBackground,
    l10n.searchSuggestPermission,
    l10n.searchSuggestTextSize,
  ];

  @override
  ConsumerState<SettingsSearchPage> createState() => _SettingsSearchPageState();
}

class _SettingsSearchPageState extends ConsumerState<SettingsSearchPage> {
  final _field = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _fill(String text) {
    _field.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {});
  }

  void _clear() {
    _field.clear();
    setState(() {});
    _focus.requestFocus();
  }

  void _remember() => unawaited(ref.read(recentSearchesProvider.notifier).add(_field.text));

  void _openSpot(SettingSpot spot, {required bool available}) {
    _remember();
    final session = ref.read(currentSessionProvider);
    if (available) {
      unawaited(openSpot(context, spot, sessionId: session));
      return;
    }
    // Put away by 精简模式: its switches, where it comes back.
    bool putAway(SpotCondition? condition) => switch (condition) {
      SpotCondition.communityShown => true,
      _ => false,
    };
    if (putAway(spot.condition) || (!spot.isEntry && putAway(SettingsIndex.page(spot.page).condition))) {
      unawaited(openSpot(context, Spots.slimMode, sessionId: session));
      return;
    }
    // Not there right now: the page it would be on, which says why.
    final page = spot.isEntry ? SettingsIndex.page(spot.opens!).parent ?? SettingsPageId.hub : spot.page;
    unawaited(
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => settingsPage(page, sessionId: session))),
    );
  }

  void _openFeature(FeatureItem item) {
    _remember();
    final session = ref.read(currentSessionProvider);
    if (item.native case final page?) {
      unawaited(Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page(session))));
    } else if (item.action case final action?) {
      unawaited(Future.sync(() => action(context, ref, session)));
    } else if (item.webFor(session) case final target?) {
      ref.read(dshWebOpenerProvider)(context, ref, target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final query = _field.text;
    ref.watch(_pluginSpotsProvider); // alive between searches, as before the index
    final androidFeatures = ref.watch(androidSystemFeaturesProvider);
    List<SearchHit> search({required bool androidFeatures}) =>
        ref.watch(_searchIndexProvider((androidFeatures: androidFeatures, locale: l10n.localeName))).search(query);
    final hits = query.trim().isEmpty ? const <SearchHit>[] : search(androidFeatures: androidFeatures);
    final session = ref.watch(currentSessionProvider);
    return AppPage(
      title: l10n.searchSettingsHint,
      hero: Padding(
        padding: const EdgeInsets.fromLTRB(SettingsMetrics.inset, 6, SettingsMetrics.inset, 16),
        child: SearchCapsule(
          key: const ValueKey('settings-search-field'),
          controller: _field,
          focusNode: _focus,
          autofocus: true,
          hint: l10n.searchSettingsHint,
          onChanged: (_) => setState(() {}),
          onClear: _clear,
        ),
      ),
      slivers: [
        SliverList.list(
          children: [
            if (query.trim().isEmpty)
              ..._idle(context)
            else if (hits.isEmpty)
              _NoResults(query: query.trim(), notHere: !androidFeatures && search(androidFeatures: true).isNotEmpty)
            else ...[
              for (final (title, group) in [
                (l10n.commonSettings, hits.where((h) => !h.isFeature).toList()),
                (l10n.searchFeatures, hits.where((h) => h.isFeature).toList()),
              ])
                if (group.isNotEmpty)
                  SettingsSection(
                    title: title,
                    children: [
                      for (final hit in group)
                        if (hit.spot case final spot?)
                          _SpotResult(hit: hit, spot: spot, onOpen: _openSpot)
                        else
                          SettingsTile(
                            title: hit.feature!.title,
                            titleMaxLines: 2,
                            subtitle: [l10n.hubSettingsAllFeatures, hit.section!.title].join(' › '),
                            onTap: hit.feature!.needsSession && session == null
                                ? null
                                : () => _openFeature(hit.feature!),
                          ),
                    ],
                  ),
            ],
          ],
        ),
      ],
    );
  }

  List<Widget> _idle(BuildContext context) {
    final l10n = context.l10n;
    final recent = ref.watch(recentSearchesProvider);
    return [
      SettingsSection(
        title: l10n.searchCommon,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SettingsMetrics.inset),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final word in SettingsSearchPage.suggestions(l10n))
                  CapsuleChoiceChip(label: word, selected: false, onSelected: () => _fill(word)),
              ],
            ),
          ),
        ],
      ),
      if (recent.isNotEmpty)
        SettingsSection(
          title: l10n.searchRecent,
          children: [
            for (final q in recent)
              SettingsTile(
                icon: AppIcons.history,
                tinted: false,
                title: q,
                titleMaxLines: 1,
                chevron: false,
                onTap: () => _fill(q),
              ),
          ],
        ),
    ];
  }
}

typedef _IndexKey = ({bool androidFeatures, String locale});

/// Catalog or language changes rebuild the index; query edits do not.
/// Older plugin titles use AppLocale.current even when passed a locale.
final _searchIndexProvider = Provider.autoDispose.family<SettingsSearchIndex, _IndexKey>(
  (ref, key) => SettingsSearchIndex(
    spots: [...SettingsIndex.spots, ...ref.watch(_pluginSpotsProvider)],
    features: ref.watch(featureSectionsProvider),
    zh: lookupL10n(AppLocale.zhCN),
    en: lookupL10n(AppLocale.en),
    androidFeatures: key.androidFeatures,
    ios: ref.watch(operatingSystemProvider) == 'ios',
  ),
);

/// A plugin's own settings form, found once the host has said it has one,
/// under the name 设置 › 引擎参数 › 插件 lists it by (in both languages).
/// Only when the host's settings were read already: opening search doesn't
/// ask the host for them.
final _pluginSpotsProvider = Provider.autoDispose<List<SettingSpot>>((ref) {
  if (ref.exists(pluginConfigProvider)) {
    if (ref.watch(pluginConfigProvider).value case final config?) {
      final bundles = ref.watch(installedPluginsProvider.select((s) => s.value));
      return [
        for (final ns in pluginConfigEntries(config))
          pluginFormSpot(ns, (l) => pluginConfigTitle(ns, bundles, state: config, l10n: l)),
      ];
    }
  }
  if (!ref.exists(engineSettingsProvider)) return const [];
  final settings = ref.watch(engineSettingsProvider).value;
  if (settings == null) return const [];
  // Plugins only (PluginConfigScope), so only once the plugin list was read.
  if (!ref.exists(installedPluginsProvider)) return const [];
  final scope = ref.watch(pluginConfigScopeProvider);
  return [
    for (final view in settings.namespaces.values)
      if (isPluginForm(view) && scope.allows(view.ns)) pluginFormSpot(view.ns, (_) => namespaceTitle(view.ns)),
  ];
});

class _SpotResult extends ConsumerWidget {
  const _SpotResult({required this.hit, required this.spot, required this.onOpen});

  final SearchHit hit;
  final SettingSpot spot;
  final void Function(SettingSpot spot, {required bool available}) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // An entry is there when its page is; a row when it and its page are.
    final reason =
        unavailableReason(ref, spot.condition, l10n) ??
        (spot.isEntry ? null : unavailableReason(ref, SettingsIndex.page(spot.page).condition, l10n));
    final title = spot.titleOn(harmony: ref.watch(operatingSystemProvider) == 'ohos')(l10n);
    return SettingsTile(
      title: [title, ?hit.synonym].join(l10n.viewListSeparator),
      titleMaxLines: 2,
      subtitle: reason ?? SettingsIndex.path(spot, l10n).join(' › '),
      onTap: () => onOpen(spot, available: reason == null),
    );
  }
}

/// No settings matched: the question, as typed, for 问 AI (not in 网页模式,
/// where there is no native chat to take it).
class _NoResults extends ConsumerWidget {
  const _NoResults({required this.query, required this.notHere});

  final String query;

  /// Android's version would have found it: a feature this one lacks, not a typo.
  final bool notHere;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FeatureMessage(icon: AppIcons.noResults, title: notHere ? l10n.harmonySearchUnavailable : l10n.searchNoResults),
        if (ref.watch(askAiAvailableProvider))
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SettingsMetrics.inset),
            child: AskAiLink(label: l10n.searchAskAi(query), onPressed: () => unawaited(askAiQuestion(context, query))),
          ),
      ],
    );
  }
}
