import 'dart:async';
import 'dart:io';

import 'package:dsh_client/dsh_client.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../feel/feel.dart';
import '../../l10n/l10n.dart';
import '../../share_code/guest_fs.dart';
import '../../state/engine/engine_settings_state.dart' show pluginInventoryProvider;
import '../../state/engine/hosts_state.dart';
import '../../state/plugins/local_plugin_archive.dart';
import '../../state/plugins/plugins_state.dart';
import '../../state/session/read_list_cache.dart' show ReadListStatus;
import '../common/app_dialog.dart';
import '../common/ask_ai.dart';
import '../common/brief_notice.dart';
import '../common/app_sheet.dart';
import '../features/feature_kit.dart';
import '../theme/theme.dart';
import '../theme/app_icons.dart';
import '../web/dsh_web_launcher.dart';
import '../web/web_target.dart';
import './installed_tab.dart';
import './plugin_actions.dart';
import './plugin_detail_sheet.dart';
import './plugin_homepage.dart';
import './plugin_web_pane.dart';
import './plugin_widgets.dart' show PluginAvatar;

enum PluginsTab { installed, market }

/// 插件: what is installed on the active host (switch, remove) and the
/// link to the host's standard DSH Discover page.
///
/// Installs go to the host picked in the host switcher, into the `web`
/// profile its `dsh web` runs with. Over the relay only switching works;
/// installs show the command to run on that computer.
class PluginsScreen extends ConsumerStatefulWidget {
  const PluginsScreen({super.key, this.initialTab = PluginsTab.installed, this.discoverPackage});

  final PluginsTab initialTab;
  final String? discoverPackage;

  @override
  ConsumerState<PluginsScreen> createState() => _PluginsScreenState();
}

class _PluginsScreenState extends ConsumerState<PluginsScreen> {
  PluginsTab _tab = PluginsTab.installed;
  bool _refreshing = false;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
    // A list read earlier (the chat page keeps it) may miss what was added
    // since, in the terminal or by the agent: read it again, quietly.
    if (ref.read(installedPluginsProvider).hasValue) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(ref.read(installedPluginsProvider.notifier).refresh().catchError((Object _) {}));
      });
    }
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _refreshing = true);
    try {
      await ref.read(installedPluginsProvider.notifier).refresh();
      if (mounted) {
        ref.invalidate(pluginInventoryProvider);
        ref.invalidate(pluginWebProvider);
      }
    } on Object catch (error) {
      final text = describePluginError(error).message;
      messenger?.showSnackBar(SnackBar(content: Text(appL10n.pluginsRefreshFailure(text))));
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _importLocal(PluginHost host) async {
    if (_importing) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final mux = host.client.mux;
    final generation = mux.generation;
    final ready = mux.lastReadyGenerationNumber;
    bool currentHost() =>
        mounted &&
        identical(host, ref.read(pluginHostProvider)) &&
        mux.generation == generation &&
        mux.lastReadyGenerationNumber == ready;

    setState(() => _importing = true);
    LocalPluginArchive? archive;
    var keep = false;
    try {
      final file = (await FilePicker.pickFiles()).firstOrNull;
      if (file == null || !mounted) return;
      if (!currentHost()) {
        messenger?.showBriefNotice(l10n.pluginsOperationHostChanged);
        return;
      }
      final path = file.path;
      if (!file.name.toLowerCase().endsWith('.tgz')) throw LocalPluginArchiveProblem.invalid;
      final guest = await GuestFs.local();
      if (path == null || guest == null) throw const FileSystemException('Plugin archive unavailable');
      final staged = await LocalPluginArchive.stage(File(path), guest);
      archive = staged;
      if (!mounted) return;
      if (!currentHost()) {
        messenger?.showBriefNotice(l10n.pluginsOperationHostChanged);
        return;
      }
      final existing = ref.read(installedPluginsProvider).value;
      if (ref.read(pluginListViewProvider).authoritative &&
          existing != null &&
          conflictsWithLocalInstall(existing, staged.name)) {
        messenger?.showSnackBar(
          SnackBar(
            content: Text(l10n.pluginsActionFailure(l10n.statePluginAlreadyInstalled, l10n.statePluginUninstallFirst)),
          ),
        );
        return;
      }
      final confirmed = await showAppDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(l10n.pluginsImportLocal),
          scrollable: true,
          content: Text(l10n.pluginsImportLocalConfirm(staged.name, staged.version)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog, false), child: Text(l10n.commonCancel)),
            FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(l10n.commonInstall)),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      if (!currentHost()) {
        messenger?.showBriefNotice(l10n.pluginsOperationHostChanged);
        return;
      }
      final spec = staged.spec;
      final job = await runPluginInstall(
        context,
        PluginInstallRequest(name: staged.name, spec: spec, localArchive: true),
      );
      keep =
          job.request.spec == spec &&
          (job.result?.succeeded == true ||
              job.result?.bundle != null ||
              job.failure?.canApproveBuilds == true ||
              job.failure?.kind == PluginFailureKind.resultUnknown);
    } on Object catch (error) {
      if (mounted) {
        messenger?.showBriefNotice(switch (error) {
          LocalPluginArchiveProblem.invalid => l10n.pluginsImportLocalInvalid,
          LocalPluginArchiveProblem.tooLarge => l10n.pluginsImportLocalTooLarge,
          _ => l10n.pluginsImportLocalReadFailed,
        });
      }
    } finally {
      try {
        if (!keep) await archive?.discard();
      } on FileSystemException {
        messenger?.showBriefNotice(l10n.pluginsImportLocalReadFailed);
      } finally {
        if (mounted) setState(() => _importing = false);
      }
    }
  }

  final _search = TextEditingController();
  String? _selected;
  String? _item;
  String? _row;
  String? _webTab;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _select(PluginBundle bundle) {
    FocusScope.of(context).unfocus();
    setState(() {
      _selected = bundle.name;
      _row = null;
      _item = null;
      _tab = PluginsTab.installed;
      _webTab = null;
    });
  }

  void _selectItem(String id) {
    FocusScope.of(context).unfocus();
    setState(() {
      _selected = null;
      _item = id;
      _row = null;
      _tab = PluginsTab.installed;
      _webTab = null;
    });
  }

  void _changeTab(PluginsTab tab, [String? id]) {
    FocusScope.of(context).unfocus();
    setState(() {
      _tab = tab;
      _webTab = id;
    });
  }

  Future<void> _add(PluginHost host) async {
    final l10n = context.l10n;
    final local = await showAppSheet<bool>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(l10n.pluginsAddPlugin),
          ListTile(
            leading: const Icon(AppIcons.folderOpen),
            title: Text(l10n.pluginsImportLocal),
            subtitle: const Text('.tgz'),
            onTap: () => Navigator.pop(sheet, true),
          ),
          ListTile(
            leading: const Icon(AppIcons.webApp),
            title: Text(l10n.pluginsMarketTitle),
            onTap: () => Navigator.pop(sheet, false),
          ),
        ],
      ),
    );
    if (!mounted || local == null || !identical(host, ref.read(pluginHostProvider))) return;
    if (local) {
      await _importLocal(host);
    } else {
      _changeTab(PluginsTab.market);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final host = ref.watch(pluginHostProvider);
    final view = ref.watch(pluginListViewProvider);
    final bundles = ref.watch(installedPluginsProvider).value ?? const <PluginBundle>[];
    final webState = ref.watch(pluginWebProvider);
    final ready = host != null && !host.safeMode && view.authoritative && !view.readOnly;
    final web = ready && host.isLocal && !webState.isLoading ? webState.asData?.value : null;
    final index = web == null ? null : ref.watch(pluginWebIndexProvider);
    final tabs = index?.tabs ?? const <String, String>{};
    final items = index?.items ?? const <String, String>{};
    final item = items.containsKey(_item) ? _item : null;
    final selected = view.authoritative && host != null && (!view.readOnly || view.status == ReadListStatus.updating)
        ? bundles.where((b) => b.name == _selected && bundleGroup(b) != BundleGroup.hidden).firstOrNull
        : null;
    final webTab = tabs.containsKey(_webTab) ? _webTab : null;
    final mine = _tab == PluginsTab.installed && webTab == null;
    final row =
        mine &&
            selected != null &&
            selected.enabled &&
            _row != null &&
            selected.rows.any((r) => r.rowId == _row) &&
            (index?.hasRow(selected.name, _row!) ?? false)
        ? _row
        : null;
    final pane = _tab == PluginsTab.market && tabs.containsKey('discover') ? 'discover' : webTab;
    ref.listen(pluginHostProvider, (previous, next) {
      if (identical(previous?.client, next?.client)) return;
      _search.clear();
      setState(() {
        _selected = null;
        _row = null;
        _item = null;
        _webTab = null;
      });
    });
    ref.listen(installedPluginsProvider, (_, next) {
      if (_selected != null && next.asData?.value?.any((b) => b.name == _selected) == false) {
        setState(() {
          _selected = null;
          _row = null;
        });
      }
    });

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) {
            final wide = bounds.maxWidth >= 700 && MediaQuery.textScalerOf(context).scale(14) <= 23;
            final details = !wide && mine && (selected != null || item != null);
            final nested = details || !mine || row != null;
            void back() {
              if (row != null) {
                setState(() => _row = null);
              } else if (details) {
                setState(() {
                  _selected = null;
                  _row = null;
                  _item = null;
                });
              } else if (!mine) {
                _changeTab(PluginsTab.installed);
              } else {
                Navigator.maybePop(context);
              }
            }

            final extras = tabs.entries.where((e) => e.key != 'discover').toList();
            final active = _tab == PluginsTab.market
                ? 1
                : webTab == null
                ? 0
                : 2 + extras.indexWhere((e) => e.key == webTab);
            final tabBar = DefaultTabController(
              key: ValueKey((active, extras.map((e) => e.key).join('\n'))),
              length: 2 + extras.length,
              initialIndex: active,
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                dividerColor: Colors.transparent,
                onTap: (i) =>
                    _changeTab(i == 1 ? PluginsTab.market : PluginsTab.installed, i >= 2 ? extras[i - 2].key : null),
                tabs: [
                  Tab(text: l10n.pluginsMyPlugins),
                  Tab(text: l10n.pluginsMarketTitle),
                  for (final entry in extras) Tab(text: entry.value),
                ],
              ),
            );
            final canAdd = host != null && host.isLocal && host.canInstall;
            final add = canAdd && !_importing ? () => unawaited(_add(host)) : null;
            final toolbar = Row(
              children: [
                IconButton(icon: const Icon(AppIcons.back), tooltip: l10n.commonBack, onPressed: back),
                Expanded(
                  child: wide
                      ? tabBar
                      : Text(
                          details ? l10n.hubPluginDetails : l10n.pluginsTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                ),
                if (pane != null)
                  IconButton(
                    icon: const Icon(AppIcons.openExternal),
                    tooltip: l10n.pluginsWebExpand,
                    onPressed: () => openDshWeb(
                      context,
                      ref,
                      target: DshWebTarget(panel: DshWebPanel.plugins, pluginsTab: pane),
                    ),
                  ),
                const AskAiButton(AskAiTopic.plugins),
                IconButton(
                  icon: const Icon(AppIcons.refresh),
                  tooltip: l10n.pluginsRefresh,
                  onPressed: _refreshing ? null : () => unawaited(_refresh()),
                ),
                if (canAdd && wide)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: AppSpace.md),
                    child: FilledButton.icon(
                      icon: const Icon(AppIcons.add, size: 18),
                      label: Text(_importing ? l10n.pluginsInstalling : l10n.pluginsAddPlugin),
                      onPressed: add,
                    ),
                  )
                else if (canAdd)
                  IconButton(icon: const Icon(AppIcons.add), tooltip: l10n.pluginsAddPlugin, onPressed: add),
              ],
            );

            final directory = RefreshIndicator(
              onRefresh: feelRefresh(_refresh),
              child: CustomScrollView(
                key: const PageStorageKey('plugins-directory'),
                primary: false,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  const SliverToBoxAdapter(child: SizedBox(height: AppSpace.md)),
                  if (host == null && view.value == null)
                    const SliverToBoxAdapter(child: _NotConnected())
                  else
                    InstalledPluginsSliver(
                      search: _search,
                      compact: wide,
                      selected: selected?.name,
                      items: items,
                      activeItem: item,
                      onItem: _selectItem,
                      onSelect: _select,
                      onBrowse: () => _changeTab(PluginsTab.market),
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: AppSpace.xxl)),
                ],
              ),
            );
            Widget content() {
              if (item != null && web != null) return PluginWebPane(session: web, item: item);
              if (selected == null) {
                return Center(
                  child: SingleChildScrollView(
                    child: EmptyView(
                      art: const ExcludeSemantics(child: PluginAvatar(name: '', size: 72)),
                      title: l10n.pluginsChooseTitle,
                      message: l10n.pluginsChooseHint,
                    ),
                  ),
                );
              }
              if (row != null && web != null) {
                return PluginWebPane(session: web, name: selected.name, row: row);
              }
              return BundleSheet(
                key: ValueKey(selected.name),
                name: selected.name,
                initial: selected,
                ownerRoute: ModalRoute.of(context),
                onSelectRow: (id) => setState(() => _row = id),
              );
            }

            final body = switch (pane) {
              final id? when web != null => PluginWebPane(session: web, tab: id),
              _ when !mine => _market(host, bundles, view.readOnly, webState.isLoading),
              _ when wide => Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: (bounds.maxWidth * .3).clamp(240.0, 350.0), child: directory),
                  const VerticalDivider(width: 1),
                  Expanded(child: content()),
                ],
              ),
              _ => details ? content() : directory,
            };

            return PopScope(
              canPop: !nested,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop && nested) back();
              },
              child: Column(
                children: [
                  toolbar,
                  if (!wide && !details) tabBar,
                  if (host != null && (!host.isLocal || !host.canInstall))
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.xs),
                      child: Text(_subtitle(host), style: Theme.of(context).textTheme.bodySmall),
                    ),
                  if (_refreshing) const LinearProgressIndicator() else const Divider(height: 1),
                  Expanded(child: body),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _market(PluginHost? host, List<PluginBundle> bundles, bool readOnly, bool loading) {
    final l10n = context.l10n;
    final indexes = pluginIndexesBundle(bundles);
    final setup = !readOnly && host != null && !host.safeMode && indexes != null && !indexes.enabled;
    void openWeb() => openDshWeb(
      context,
      ref,
      target: indexes != null && !indexes.enabled ? pluginHomepageTarget(indexes) : dshDiscoverTarget,
    );
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading) const LinearProgressIndicator(),
            EmptyView(
              art: ExcludeSemantics(
                child: PluginAvatar(name: indexes?.name ?? '', icon: indexes?.meta?.icon, size: 64),
              ),
              title: l10n.pluginsDshDiscover,
              message: [
                l10n.pluginsDshDiscoverHint,
                if (widget.discoverPackage case final name?) '${l10n.hubPluginPackageName}: $name',
              ].join('\n\n'),
              actionLabel: setup ? l10n.pluginsCustomIndexes : l10n.commonOpenInWeb,
              onAction: setup
                  ? () {
                      _search.clear();
                      _select(indexes);
                    }
                  : openWeb,
            ),
            if (setup)
              TextButton.icon(
                icon: const Icon(AppIcons.openExternal),
                label: Text(l10n.commonOpenInWeb),
                onPressed: openWeb,
              ),
          ],
        ),
      ),
    );
  }

  static String _subtitle(PluginHost? host) {
    if (host == null) return appL10n.pluginsConnectToManage;
    if (host.safeMode) return appL10n.pluginsSafeModeOperationsBlocked;
    if (host.installRefused) return appL10n.marketInstallRefused;
    if (!host.canInstall) return appL10n.pluginsRelayToggleOnly(host.label);
    return host.kind == HostKind.local ? appL10n.pluginsInstallThisPhone : appL10n.pluginsInstallHost(host.label);
  }
}

class _NotConnected extends StatelessWidget {
  const _NotConnected();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return EmptyView(
      icon: AppIcons.disconnected,
      title: l10n.commonEngineUnreachable,
      message: l10n.pluginsOfflineDescription,
      padding: EdgeInsets.fromLTRB(32, 24, 32, 8),
    );
  }
}

/// A failure with one retry, shared by both tabs.
class PluginsErrorCard extends StatelessWidget {
  const PluginsErrorCard({super.key, required this.title, required this.message, required this.onRetry});

  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return EmptyView(
      icon: AppIcons.error,
      title: title,
      message: message,
      actionLabel: l10n.commonRetry,
      onAction: onRetry,
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 8),
    );
  }
}

/// Loading: a small quiet ring with one line.
class PluginsLoading extends StatelessWidget {
  const PluginsLoading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => QuietSpinner(label: text);
}
