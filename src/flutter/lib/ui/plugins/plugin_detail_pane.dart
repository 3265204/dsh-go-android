import 'dart:async';

import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../feel/feel.dart';
import '../../l10n/l10n.dart';
import '../../plugins/native/native_state.dart';
import '../../state/engine/engine_settings_state.dart';
import '../../state/plugins/plugins_state.dart';
import '../common/list_page_row.dart';
import '../theme/theme.dart';
import './connector_accounts.dart';
import './official_connectors.dart' show isOfficialConnectorPackage;
import './plugin_actions.dart';
import './plugin_homepage.dart';
import './plugin_load_status.dart';
import './plugin_reload_action.dart';
import './plugin_web_pane.dart';
import './plugin_widgets.dart';

/// The two-pane view and the narrow-screen details use the same selection.
/// Credentials and install actions stay in Flutter when a plugin supplies UI.
class PluginDetailPane extends ConsumerStatefulWidget {
  const PluginDetailPane({
    super.key,
    required this.bundle,
    required this.action,
    required this.onSelectRow,
    this.share,
    this.job,
  });

  final PluginBundle bundle;
  final Widget action;
  final ValueChanged<String> onSelectRow;
  final Widget? share;
  final PluginInstallJob? job;

  @override
  ConsumerState<PluginDetailPane> createState() => _PluginDetailPaneState();
}

class _PluginDetailPaneState extends ConsumerState<PluginDetailPane> {
  bool _version = false;

  @override
  Widget build(BuildContext context) {
    final bundle = widget.bundle;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final host = ref.watch(pluginHostProvider);
    final locale = ref.watch(nativeLocaleProvider);
    final display = bundle.title(locale);
    final error = bundleErrorText(bundle);
    final job = widget.job;
    final canSwitch =
        host != null && !host.safeMode && bundle.readOnlyReason == null && (bundle.installed || bundle.optional);
    final browser = ref.watch(pluginWebProvider);
    final index = ref.watch(pluginWebIndexProvider);
    final web = !browser.isLoading && host?.isLocal == true ? browser.asData?.value : null;
    final hasConfig = bundle.enabled && web != null && index.configs.contains(bundle.name);
    return ListView(
      key: PageStorageKey('plugin-detail:${bundle.name}'),
      primary: false,
      padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.lg, AppSpace.xl, AppSpace.xxl),
      children: [
        Row(
          children: [
            PluginAvatar(name: bundle.name, title: display, icon: bundle.meta?.icon, size: 44),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(display, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
                  if (bundle.version case final version?) Text('v$version', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            ?widget.share,
            if (canSwitch)
              Semantics(
                label: l10n.commonEnable,
                child: Switch.adaptive(
                  value: bundle.enabled,
                  onChanged: feelToggle((v) => unawaited(togglePluginBundle(context, bundle, v))),
                ),
              ),
          ],
        ),
        if (bundle.summary(locale) case final summary?) ...[
          const SizedBox(height: AppSpace.md),
          SelectableText(summary, style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
        ],
        if (error.isNotEmpty) ...[
          const SizedBox(height: AppSpace.md),
          PluginFailureBox(
            failure: PluginFailure(
              PluginFailureKind.unknown,
              l10n.hubPluginNotLoaded,
              error,
              detail: bundle.error?.diagnostic,
            ),
          ),
        ],
        if (job != null && job.isActive) ...[
          const SizedBox(height: AppSpace.md),
          PluginInstallProgress(
            job: job,
            onCancel: () => unawaited(ref.read(pluginInstallsProvider.notifier).cancel(bundle.name)),
          ),
        ],
        if (bundle.isOnDemand) ...[
          const SizedBox(height: AppSpace.lg),
          PluginTrustNote(local: host?.isLocal ?? true),
          const SizedBox(height: AppSpace.lg),
          widget.action,
        ],
        const SizedBox(height: AppSpace.sm),
        DefaultTabController(
          length: 2,
          initialIndex: _version ? 1 : 0,
          child: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            onTap: (index) => setState(() => _version = index == 1),
            tabs: [
              Tab(text: l10n.commonSettings),
              Tab(text: l10n.pluginsVersionInfo),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        if (_version) ...[
          _Info(title: l10n.hubPluginPackageName, value: bundle.name),
          if ((bundle.version ?? bundle.installTargetVersion) case final version?)
            _Info(title: l10n.commonVersion, value: version),
          if (bundle.source case final source?)
            _Info(title: l10n.hubPluginSource, value: pluginSourceLabel(l10n, source)),
        ] else ...[
          if (hasConfig) ...[
            ClipRRect(
              borderRadius: AppShape.radiusSm,
              child: PluginWebPane(session: web, name: bundle.name),
            ),
            const SizedBox(height: AppSpace.sm),
          ] else if (bundle.enabled && browser.isLoading)
            const LinearProgressIndicator(),
          if (bundle.enabled && isOfficialConnectorPackage(bundle.name))
            ConnectorAccountSection(
              where: (account) => account.packageName == bundle.name,
              hint: true,
              margin: EdgeInsets.zero,
              gap: AppSpace.lg,
            ),
          if (bundle.rows.isNotEmpty) _Components(bundle: bundle, web: web, onSelect: widget.onSelectRow),
          PluginLoadStatus(bundle: bundle),
          if (!bundle.isOnDemand) ...[
            const SizedBox(height: AppSpace.md),
            PluginHomepageButton(bundle: bundle),
            PluginReloadAction(bundle: bundle),
          ],
        ],
        if (bundle.removable && !bundle.isOnDemand) ...[const SizedBox(height: AppSpace.lg), widget.action],
      ],
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.title, required this.value});
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: AppSpace.xs),
        SelectableText(value),
      ],
    ),
  );
}

/// listPlugins supplies the read-only reason, which inventory alone lacks.
final _entries = FutureProvider.autoDispose<List<PluginEntry>>((ref) async {
  final host = ref.watch(pluginHostProvider);
  ref.watch(installedPluginsProvider);
  if (host == null || host.safeMode) return const [];
  return host.client.listPlugins();
}, retry: (_, _) => null);

class _Components extends ConsumerStatefulWidget {
  const _Components({required this.bundle, required this.web, required this.onSelect});
  final PluginBundle bundle;
  final PluginWebSession? web;
  final ValueChanged<String> onSelect;

  @override
  ConsumerState<_Components> createState() => _ComponentsState();
}

class _ComponentsState extends ConsumerState<_Components> {
  bool _changing = false;

  Future<void> _toggle(PluginHost host, PluginEntry entry, bool value) async {
    if (_changing ||
        !identical(ref.read(pluginHostProvider), host) ||
        !(ref.read(_entries).asData?.value.contains(entry) ?? false)) {
      return;
    }
    setState(() => _changing = true);
    try {
      await togglePluginEntry(context, host, entry, value);
    } finally {
      if (mounted) {
        ref.invalidate(_entries);
        ref.invalidate(pluginInventoryProvider);
        setState(() => _changing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bundle = widget.bundle;
    final l10n = context.l10n;
    final host = ref.watch(pluginHostProvider);
    final locale = ref.watch(nativeLocaleProvider);
    final entries = bundle.enabled ? ref.watch(_entries).asData?.value : null;
    Widget component(PluginBundleRow row, bool wide) {
      final entry = entries?.where((e) => e.entryId == row.entryId && e.moduleName == row.moduleName).singleOrNull;
      final status = !bundle.enabled
          ? InventoryStatus.off
          : entry == null
          ? null
          : inventoryStatus(enabled: entry.enabled, fiberPhase: entry.fiberPhase);
      final title = row.meta?.title?.resolve(locale) ?? row.moduleName;
      final description =
          row.meta?.description?.resolve(locale) ?? (bundle.rows.length == 1 ? bundle.summary(locale) : null);
      final label = pluginStatusLabel(l10n, status);
      final color = status == InventoryStatus.running ? DshColors.of(context).success : null;
      final configurable = bundle.enabled && (widget.web?.index.hasRow(bundle.name, row.rowId) ?? false);
      final toggle =
          host != null &&
              !host.safeMode &&
              entry != null &&
              entry.entryId.isNotEmpty &&
              entry.readOnlyReason == null &&
              bundle.readOnlyReason == null
          ? Switch.adaptive(
              value: entry.enabled,
              onChanged: feelToggle(_changing ? null : (v) => unawaited(_toggle(host, entry, v))),
            )
          : null;
      return ListPageRow(
        leading: ExcludeSemantics(
          child: PluginAvatar(name: row.moduleName, icon: row.meta?.icon, artwork: PluginArtwork.component, size: 32),
        ),
        title: title,
        titleMaxLines: 3,
        subtitle: wide ? description : label,
        subtitleMaxLines: 2,
        subtitleColor: wide ? null : color,
        onTap: configurable ? () => widget.onSelect(row.rowId) : null,
        chevron: configurable,
        trailingSemanticLabel: toggle == null ? null : title,
        trailing: wide
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (color != null) ...[
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: AppSpace.sm),
                  ],
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                  if (toggle != null) ...[const SizedBox(width: AppSpace.md), toggle],
                ],
              )
            : toggle,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpace.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.hubPluginComponents, style: Theme.of(context).textTheme.titleMedium),
            Text(l10n.hubPluginComponentCount(bundle.rows.length), style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        LayoutBuilder(
          builder: (context, bounds) {
            final wide = bounds.maxWidth >= 480 && MediaQuery.textScalerOf(context).scale(14) <= 18;
            return ListPageCard(
              margin: EdgeInsets.zero,
              children: [for (final row in bundle.rows) component(row, wide)],
            );
          },
        ),
      ],
    );
  }
}
