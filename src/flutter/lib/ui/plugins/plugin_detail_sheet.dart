import 'dart:async';

import 'package:dsh_client/dsh_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../feel/feel.dart';
import '../../l10n/l10n.dart';
import '../../plugins/native/native_state.dart';
import '../../share_code/plugin_share.dart' show sharedPluginFromBundle;
import '../../state/plugins/plugins_state.dart';
import '../common/app_sheet.dart';
import '../common/list_page_row.dart';
import '../share_code/plugin_share_sheet.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import './connector_accounts.dart';
import './official_connectors.dart' show isOfficialConnectorPackage;
import './plugin_reload_action.dart';
import './plugin_actions.dart';
import './plugin_load_status.dart';
import './plugin_homepage.dart';
import './plugin_widgets.dart';
import './plugin_summary_widgets.dart';
import './plugin_detail_pane.dart';

/// Installed bundle detail: switch, components, problems, remove.
Future<void> showBundleSheet(BuildContext context, PluginBundle bundle) {
  final ownerRoute = ModalRoute.of(context);
  return showAppSheet<void>(
    context,
    heightFactor: 0.75,
    builder: (_) => BundleSheet(name: bundle.name, initial: bundle, ownerRoute: ownerRoute),
  );
}

/// The share key in a plugin sheet's header.
class _ShareKey extends StatelessWidget {
  const _ShareKey({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) =>
      SheetIconButton(icon: AppIcons.share, tooltip: context.l10n.hubPluginShare, onPressed: onPressed);
}

class BundleSheet extends ConsumerWidget {
  const BundleSheet({
    super.key,
    required this.name,
    required this.initial,
    this.title,
    this.ownerRoute,
    this.onSelectRow,
  });

  final ValueChanged<String>? onSelectRow;

  final Route<dynamic>? ownerRoute;

  final String name;
  final PluginBundle initial;
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = DshColors.of(context);
    final host = ref.watch(pluginHostProvider);
    final bundles = ref.watch(installedPluginsProvider).value;
    final bundle = bundles?.where((b) => b.name == name).firstOrNull ?? initial;
    final gone = bundles != null && !bundles.any((b) => b.name == name && bundleGroup(b) != BundleGroup.hidden);
    final job = ref.watch(pluginInstallsProvider.select((jobs) => jobs[name]));
    final summary = bundle.summary(ref.watch(nativeLocaleProvider));
    final error = bundleErrorText(bundle);
    final canSwitch = bundle.readOnlyReason == null && (bundle.installed || bundle.optional) && !gone;
    final shareable = !gone && sharedPluginFromBundle(bundle) != null;
    if (onSelectRow case final select?) {
      if (gone || host == null || ref.watch(pluginListViewProvider).readOnly) {
        return const Center(child: CircularProgressIndicator());
      }
      return PluginDetailPane(
        key: ValueKey(bundle.name),
        bundle: bundle,
        onSelectRow: select,
        job: job,
        action: _action(context, host, bundle, job, gone),
        share: shareable ? _ShareKey(onPressed: () => unawaited(shareInstalledPlugin(context, bundle))) : null,
      );
    }
    final display = bundle.title(ref.watch(nativeLocaleProvider));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(
          title ?? l10n.hubPluginDetails,
          actions: [if (shareable) _ShareKey(onPressed: () => unawaited(shareInstalledPlugin(context, bundle)))],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            children: [
              PluginHero(
                avatar: PluginAvatar(name: bundle.name, title: display, icon: bundle.meta?.icon, size: 64),
                title: display,
                subtitle: display == bundle.name ? '' : bundle.name,
                monoSubtitle: true,
                badges: [if (bundle.official) PluginBadge(l10n.hubPluginOfficial, tone: PluginBadgeTone.official)],
              ),
              if (summary != null) ...[
                const SizedBox(height: 16),
                SelectableText(summary, style: theme.textTheme.bodyMedium?.copyWith(height: 1.7)),
              ],
              if (error.isNotEmpty) ...[
                const SizedBox(height: 16),
                PluginFailureBox(
                  failure: PluginFailure(
                    PluginFailureKind.unknown,
                    l10n.hubPluginNotLoaded,
                    error,
                    detail: bundle.error?.diagnostic,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              if (canSwitch) ...[
                ListPageCard(
                  margin: EdgeInsets.zero,
                  children: [
                    MergeSemantics(
                      child: ListPageRow(
                        icon: AppIcons.power,
                        title: l10n.commonEnable,
                        onTap: () => unawaited(togglePluginBundle(context, bundle, !bundle.enabled)),
                        trailing: Switch.adaptive(
                          value: bundle.enabled,
                          onChanged: feelToggle((v) => unawaited(togglePluginBundle(context, bundle, v))),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              // An official connector signs in here (飞书, Notion ...); other
              // plugins' accounts stay on the connectors page.
              if (!gone && bundle.enabled && isOfficialConnectorPackage(bundle.name))
                ConnectorAccountSection(
                  where: (account) => account.packageName == bundle.name,
                  hint: true,
                  margin: EdgeInsets.zero,
                  gap: 16,
                ),
              ListPageCard(
                margin: EdgeInsets.zero,
                children: [
                  if (bundle.version case final version?) ListPageRow(title: l10n.commonVersion, value: version),
                  if (bundle.source case final source?)
                    ListPageRow(title: l10n.hubPluginSource, value: pluginSourceLabel(l10n, source)),
                  if (bundle.rows.isNotEmpty)
                    ListPageRow(
                      title: l10n.hubPluginComponents,
                      value: l10n.hubPluginComponentCount(bundle.rows.length),
                    ),
                ],
              ),
              if (bundle.rows.length > 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Text(
                    [for (final row in bundle.rows) row.meta?.title?.resolve() ?? row.moduleName]
                        .join(l10n.hubPluginComponentSeparator),
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.textTertiary, height: 1.6),
                  ),
                ),
              if (!gone && !bundle.isOnDemand)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: PluginHomepageButton(bundle: bundle),
                ),
              if (!gone) PluginReloadAction(bundle: bundle),
              if (!gone) PluginLoadStatus(bundle: bundle),
              if (job != null && job.isActive) ...[
                const SizedBox(height: 16),
                PluginInstallProgress(
                  job: job,
                  onCancel: () => unawaited(ref.read(pluginInstallsProvider.notifier).cancel(name)),
                ),
              ],
              if (bundle.isOnDemand) ...[const SizedBox(height: 16), PluginTrustNote(local: host?.isLocal ?? true)],
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: _action(context, host, bundle, job, gone),
          ),
        ),
      ],
    );
  }

  Widget _action(BuildContext context, PluginHost? host, PluginBundle bundle, PluginInstallJob? job, bool gone) {
    final l10n = context.l10n;
    final colors = DshColors.of(context);
    const size = Size.fromHeight(48);
    if (host == null || gone) return const SizedBox.shrink();
    if (bundle.isOnDemand) {
      final spec = bundle.installTargetSpec!;
      if (host.safeMode) {
        return FilledButton(
          style: FilledButton.styleFrom(minimumSize: size),
          onPressed: null,
          child: Text(l10n.hubPluginSafeModeInstall),
        );
      }
      if (host.installRefused) {
        return FilledButton(
          style: FilledButton.styleFrom(minimumSize: size),
          onPressed: null,
          child: Text(l10n.marketInstallRefused, maxLines: 1, overflow: TextOverflow.ellipsis),
        );
      }
      if (!host.canInstall) {
        return FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: size),
          icon: const Icon(AppIcons.command, size: 18),
          label: Text(l10n.hubPluginInstallCommand),
          onPressed: () => unawaited(
            showPluginCommandSheet(
              context,
              title: l10n.hubPluginInstallComputer,
              command: pluginInstallCommand(spec),
              hostLabel: host.label,
            ),
          ),
        );
      }
      return FilledButton(
        style: FilledButton.styleFrom(minimumSize: size),
        onPressed: job?.isActive ?? false
            ? null
            : () => unawaited(
                runPluginInstall(context, PluginInstallRequest(name: bundle.name, spec: spec, title: bundle.title())),
              ),
        child: Text(job?.isActive ?? false ? l10n.hubPluginInstalling : l10n.commonInstall),
      );
    }
    if (!bundle.removable) return const SizedBox.shrink();
    if (host.safeMode) {
      return FilledButton(
        style: FilledButton.styleFrom(minimumSize: size),
        onPressed: null,
        child: Text(l10n.hubPluginSafeModeRemove),
      );
    }
    if (host.installRefused) {
      return FilledButton(
        style: FilledButton.styleFrom(minimumSize: size),
        onPressed: null,
        child: Text(l10n.marketRemoveRefused, maxLines: 1, overflow: TextOverflow.ellipsis),
      );
    }
    if (!host.canInstall) {
      return OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: size),
        icon: const Icon(AppIcons.command, size: 18),
        label: Text(l10n.hubPluginRemoveCommand),
        onPressed: () => unawaited(
          showPluginCommandSheet(
            context,
            title: l10n.hubPluginRemoveComputer,
            command: 'dsh plugin --profile $pluginProfile remove ${bundle.name}',
            hostLabel: host.label,
          ),
        ),
      );
    }
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: size,
        foregroundColor: colors.danger,
        side: BorderSide(color: colors.danger.withValues(alpha: 0.5)),
      ),
      icon: const Icon(AppIcons.delete, size: 18),
      label: Text(l10n.hubPluginUninstall),
      onPressed: () => unawaited(removePluginBundle(context, bundle, ownerRoute: ownerRoute)),
    );
  }
}
