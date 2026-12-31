import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/app_icons.dart';
import '../web/dsh_web_launcher.dart';
import '../web/web_target.dart';

/// Opens the installed bundle in DSH Web, using the standard package identity.
/// A label is only a fallback for older DSH pages without package markers.
DshWebTarget pluginHomepageTarget(PluginBundle bundle) =>
    DshWebTarget(pluginPackage: bundle.name, pluginItem: [bundle.name, ...?bundle.meta?.title?.all]);

class PluginHomepageButton extends ConsumerWidget {
  const PluginHomepageButton({super.key, required this.bundle});

  final PluginBundle bundle;

  @override
  Widget build(BuildContext context, WidgetRef ref) => OutlinedButton.icon(
    onPressed: () => openDshWeb(context, ref, target: pluginHomepageTarget(bundle)),
    icon: const Icon(AppIcons.webApp),
    label: Text(context.l10n.pluginsOpenHomepage),
  );
}
