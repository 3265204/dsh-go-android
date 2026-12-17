import 'package:dsh_client/dsh_client.dart';

import './share_models.dart';
import './share_net.dart';

/// An installed bundle; null for local installs and official entries that
/// only switch (those travel inside a profile, not on their own).
SharedPlugin? sharedPluginFromBundle(PluginBundle bundle) => SharedPlugin.fromInstalledSource(
  name: bundle.name,
  source: bundle.source,
  version: bundle.version,
  title: bundle.title(),
  summary: bundle.summary(),
);

/// Adds the registry's integrity (and the publisher as author when none is
/// known). Unchanged when the registry doesn't answer in time.
Future<SharedPlugin> withNpmFacts(ShareNet net, SharedPlugin plugin) async {
  if (plugin.source != PluginSourceKind.npm || plugin.version == null) return plugin;
  final facts = await net
      .npmFacts(plugin.name, plugin.version!)
      .timeout(const Duration(seconds: 8), onTimeout: () => null);
  if (facts == null) return plugin;
  return plugin.copyWith(integrity: facts.integrity, author: plugin.author ?? facts.publisher);
}
