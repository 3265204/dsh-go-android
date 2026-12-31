import 'dart:async';

import 'package:dsh_client/dsh_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../feel/feel.dart';
import '../../l10n/l10n.dart';
import '../../plugins/native/native_state.dart';
import '../../state/plugins/plugins_state.dart';
import '../common/list_page_row.dart';
import '../common/read_list_status.dart';
import '../common/search_capsule.dart';
import '../features/feature_kit.dart';
import '../features/feature_widgets.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import './connectors_page.dart';
import './plugin_actions.dart';
import './plugin_widgets.dart';
import './plugins_screen.dart';

/// Only offer the built-in index manager as a shortcut to Discover.
PluginBundle? pluginIndexesBundle(Iterable<PluginBundle> bundles) =>
    bundles.where((b) => b.name == '@deepseek-ai/dsh-experimental-plugin-market-bundle' && b.optional).firstOrNull;

/// 「已安装」: third-party bundles of the profile, then DSH's own optional
/// and on-demand bundles. Infrastructure bundles (dsh-base, web-app, ...)
/// are not listed.
class InstalledPluginsSliver extends ConsumerStatefulWidget {
  const InstalledPluginsSliver({
    super.key,
    required this.onBrowse,
    required this.onSelect,
    required this.search,
    required this.items,
    required this.onItem,
    this.activeItem,
    this.compact = false,
    this.selected,
  });

  /// Switches to the market tab.
  final VoidCallback onBrowse;
  final ValueChanged<PluginBundle> onSelect;
  final TextEditingController search;
  final Map<String, String> items;
  final ValueChanged<String> onItem;
  final String? activeItem;
  final bool compact;
  final String? selected;

  @override
  ConsumerState<InstalledPluginsSliver> createState() => _InstalledPluginsSliverState();
}

class _InstalledPluginsSliverState extends ConsumerState<InstalledPluginsSliver> {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(installedPluginsProvider);
    final view = ref.watch(pluginListViewProvider);
    final jobs = ref.watch(pluginInstallsProvider);
    if (view.readOnly && !view.authoritative && view.value == null) {
      if (async.hasError) {
        final failure = describePluginError(async.error!);
        return SliverToBoxAdapter(
          child: PluginsErrorCard(
            title: l10n.pluginsListReadFailed,
            message: failure.message,
            onRetry: () => ref.invalidate(installedPluginsProvider),
          ),
        );
      }
      return SliverToBoxAdapter(child: PluginsLoading(l10n.pluginsReadingPlugins));
    }
    final cached = view.value;
    final bundles = cached == null
        ? async.value ?? const <PluginBundle>[]
        : [for (final row in cached.rows) row.bundle];
    final groups = {
      if (cached != null)
        for (final row in cached.rows) row.bundle.name: row.group,
    };
    BundleGroup group(PluginBundle b) => groups[b.name] ?? bundleGroup(b);
    final indexes = pluginIndexesBundle(bundles);
    final terms = widget.search.text.trim().toLowerCase().split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    bool matches(Iterable<String> fields) {
      final text = fields.join(' ').toLowerCase();
      return terms.every(text.contains);
    }

    bool matchesBundle(PluginBundle bundle) =>
        terms.isEmpty ||
        matches([bundle.name, ?bundle.description, ...?bundle.meta?.title?.all, ...?bundle.meta?.description?.all]);

    final installed = [
      for (final b in bundles)
        if (group(b) == BundleGroup.installed && matchesBundle(b)) b,
    ];
    final builtins = widget.items.entries.where((e) => matches([e.key, e.value])).toList();
    final rowIcons = {
      for (final bundle in bundles)
        for (final row in bundle.rows) row.rowId: ?row.meta?.icon,
    };
    final official = [
      for (final b in bundles)
        if (group(b) == BundleGroup.official && matchesBundle(b)) b,
      for (final b in bundles)
        if (group(b) == BundleGroup.onDemand && matchesBundle(b)) b,
    ];
    final listed = {
      for (final b in bundles)
        if (group(b) == BundleGroup.installed) b.name,
    };
    final pending = [
      for (final job in jobs.values)
        if (!view.readOnly &&
            (job.isActive ||
                (job.request.localArchive &&
                    job.phase == PluginInstallPhase.failed &&
                    job.failure?.canApproveBuilds == true)) &&
            !listed.contains(job.request.name) &&
            matches([job.request.name, ?job.request.title]))
          job,
    ];

    var index = 0;
    Widget ease(String name, Widget child) => FadeSlideIn(key: ValueKey(name), index: index++, child: child);
    Widget tile(PluginBundle bundle) => ease(
      bundle.name,
      BundleTile(
        bundle: bundle,
        readOnly: view.readOnly,
        job: view.readOnly ? null : jobs[bundle.name],
        compact: widget.compact,
        selected: widget.selected == bundle.name,
        onSelect: () => widget.onSelect(bundle),
      ),
    );
    Widget groupList(String title, List<Widget> children) => widget.compact
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.sm),
                  child: Text(title, style: Theme.of(context).textTheme.labelLarge),
                ),
                ...children,
              ],
            ),
          )
        : ListPageCard(title: title, children: children);
    return SliverMainAxisGroup(
      slivers: [
        PinnedHeaderSliver(
          child: ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SearchCapsule(
                controller: widget.search,
                hint: l10n.pluginsSearch,
                onChanged: (_) => setState(() {}),
                onClear: () => setState(widget.search.clear),
              ),
            ),
          ),
        ),
        SliverList.list(
          children: [
            if (!widget.compact && terms.isEmpty && !view.readOnly) const ConnectorsEntry(),
            if (terms.isNotEmpty && installed.isEmpty && builtins.isEmpty && official.isEmpty && pending.isEmpty)
              FeatureMessage(
                icon: AppIcons.noResults,
                title: readListHeading(l10n.pluginsNoMatchingPlugins, view.status),
              ),
            if (terms.isEmpty && installed.isEmpty && pending.isEmpty)
              groupList(readListHeading(l10n.pluginsNoThirdParty, view.status), [
                if (widget.compact)
                  _DirectoryLink(
                    avatar: PluginAvatar(name: indexes?.name ?? '', icon: indexes?.meta?.icon, size: 24),
                    title: l10n.pluginsBrowseMarket,
                    selected: false,
                    onTap: widget.onBrowse,
                  )
                else
                  ListPageRow(
                    leading: ExcludeSemantics(
                      child: PluginAvatar(name: indexes?.name ?? '', icon: indexes?.meta?.icon),
                    ),
                    title: l10n.pluginsBrowseMarket,
                    subtitle: l10n.pluginsPluginsDescription,
                    subtitleMaxLines: 2,
                    onTap: widget.onBrowse,
                  ),
              ])
            else if (installed.isNotEmpty || pending.isNotEmpty)
              groupList(readListHeading(l10n.commonInstalled, view.status), [
                for (final job in pending) ease(job.request.name, _PendingTile(job: job)),
                for (final bundle in installed) tile(bundle),
              ]),
            if (builtins.isNotEmpty) ...[
              const SizedBox(height: AppSpace.lg),
              groupList(l10n.pluginsBuiltIn, [
                for (final item in builtins)
                  ease(
                    'builtin:${item.key}',
                    _DirectoryLink(
                      avatar: PluginAvatar(
                        name: item.key,
                        title: item.value,
                        size: widget.compact ? 24 : 40,
                        artwork: PluginArtwork.builtin(item.key),
                        icon: rowIcons[item.key],
                      ),
                      title: item.value,
                      selected: widget.activeItem == item.key,
                      onTap: view.readOnly ? null : () => widget.onItem(item.key),
                    ),
                  ),
              ]),
            ],
            if (widget.compact && terms.isEmpty && !view.readOnly) const ConnectorsEntry(compact: true),
            if (official.isNotEmpty) ...[
              const SizedBox(height: AppSpace.lg),
              groupList(readListHeading(l10n.pluginsDshOfficial, view.status), [
                for (final bundle in official) tile(bundle),
              ]),
              _Footnote(l10n.pluginsOfficialToggleOnly),
            ],
          ],
        ),
      ],
    );
  }
}

/// One bundle: icon，title (+ 官方)，version / summary / problem，switch.
class BundleTile extends ConsumerWidget {
  const BundleTile({
    super.key,
    required this.bundle,
    this.job,
    this.readOnly = false,
    this.compact = false,
    this.selected = false,
    required this.onSelect,
  });

  final PluginBundle bundle;
  final PluginInstallJob? job;
  final bool readOnly;
  final bool compact;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = DshColors.of(context);
    bool currentBundle() =>
        !readOnly &&
        !ref.read(pluginListViewProvider).readOnly &&
        (ref.read(installedPluginsProvider).value?.any((b) => identical(b, bundle)) ?? false);
    final summary = bundle.summary(ref.watch(nativeLocaleProvider));
    final switchable = bundle.readOnlyReason == null && (bundle.installed || bundle.optional);
    final running = job?.isActive ?? false;
    final error = bundleErrorText(bundle);
    final subtitle = running
        ? job!.phaseLabel
        : error.isNotEmpty
        ? error
        : [?bundle.version, ?summary].join(l10n.pluginsListSeparator);
    final badges = [if (bundle.official) PluginBadge(l10n.pluginsOfficial, tone: PluginBadgeTone.official)];
    final title = bundle.title(ref.watch(nativeLocaleProvider));
    void select() {
      if (!currentBundle()) return;
      onSelect();
    }

    if (compact) {
      return _DirectoryLink(
        avatar: PluginAvatar(name: bundle.name, title: title, icon: bundle.meta?.icon, size: 24),
        title: title,
        selected: selected,
        onTap: readOnly ? null : select,
        running: running,
        error: error,
      );
    }

    Widget? trailing;
    if (running) {
      trailing = const SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(strokeWidth: 2, strokeCap: StrokeCap.round),
      );
    } else if (!readOnly && bundle.isOnDemand) {
      trailing = PluginInstallButton(onPressed: select);
    } else if (switchable || readOnly && (bundle.installed || bundle.optional)) {
      trailing = Switch.adaptive(
        value: bundle.enabled,
        onChanged: feelToggle(
          readOnly
              ? null
              : (v) {
                  if (currentBundle()) unawaited(togglePluginBundle(context, bundle, v));
                },
        ),
      );
    }

    return Semantics(
      button: !readOnly,
      child: ListPageRow(
        leading: ExcludeSemantics(
          child: PluginAvatar(name: bundle.name, title: title, icon: bundle.meta?.icon),
        ),
        leadingWidth: 40,
        title: title,
        titleStyle: pluginRowTitle(context),
        badge: badges.isEmpty ? null : Row(mainAxisSize: MainAxisSize.min, spacing: 4, children: badges),
        subtitle: subtitle.isEmpty ? null : subtitle,
        subtitleColor: error.isNotEmpty && !running ? colors.danger : null,
        trailing: trailing,
        trailingSemanticLabel: trailing is Switch && !readOnly ? title : null,
        chevron: false,
        onTap: readOnly ? null : select,
      ),
    );
  }
}

/// One selection style for built-in settings and the installed packages.
class _DirectoryLink extends StatelessWidget {
  const _DirectoryLink({
    required this.avatar,
    required this.title,
    required this.selected,
    required this.onTap,
    this.running = false,
    this.error = '',
  });

  final Widget avatar;
  final String title;
  final bool selected;
  final VoidCallback? onTap;
  final bool running;
  final String error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? scheme.secondaryContainer : Colors.transparent,
        borderRadius: AppShape.radiusSm,
        child: InkWell(
          borderRadius: AppShape.radiusSm,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.sm),
              child: Row(
                children: [
                  ExcludeSemantics(child: avatar),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected ? scheme.onSecondaryContainer : scheme.onSurface,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (running)
                    const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  else if (error.isNotEmpty)
                    Icon(AppIcons.error, size: 16, color: scheme.error, semanticLabel: error),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An install that has not shown up in the list yet.
class _PendingTile extends ConsumerWidget {
  const _PendingTile({required this.job});

  final PluginInstallJob job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final title = job.request.title ?? job.request.name;
    final awaitingApproval = job.phase == PluginInstallPhase.failed;
    return ListPageRow(
      leading: PluginAvatar(name: job.request.name, title: title),
      leadingWidth: 40,
      title: title,
      titleStyle: pluginRowTitle(context),
      subtitle: job.phaseLabel,
      trailing: awaitingApproval || job.cancellable
          ? TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: awaitingApproval
                  ? () => unawaited(approveBuildsAndRetry(context, job))
                  : () => unawaited(ref.read(pluginInstallsProvider.notifier).cancel(job.request.name)),
              child: Text(awaitingApproval ? l10n.hubPluginAllowBuilds : l10n.commonCancel),
            )
          : const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2, strokeCap: StrokeCap.round),
            ),
    );
  }
}

class _Footnote extends StatelessWidget {
  const _Footnote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
      child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: DshColors.of(context).textTertiary)),
    );
  }
}
