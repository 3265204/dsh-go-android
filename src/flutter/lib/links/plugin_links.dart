import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../share_hosted/hosted_link.dart' show hostedOrigins;
import '../state/plugins/plugins_state.dart';
import '../ui/plugins/plugin_detail_sheet.dart' show showBundleSheet;
import '../ui/plugins/plugins_screen.dart';
import './link_router.dart';

export './market_plugin_uri.dart' show marketPluginLink;

// A plugin's page in the official market: `https://go.chimneys.ai/p/<name>`
// (docs/design/plugin-seams.md). The page itself is the share host's;
// its 「用 DSH Go 打开」 hands over `dshgo://go.dshtui.com/p/<name>`, the
// same scheme as hosted conversation links, and both open the plugin's
// detail sheet here.

final _packageName = RegExp(r'^(?:@[a-z0-9][a-z0-9._~-]*/)?[a-z0-9][a-z0-9._~-]*$');

/// The package a plugin link names — https or `dshgo://`, on the share host,
/// the name encoded or not (`/p/@dsh-go/media`); null for anything else.
String? marketPluginLinkName(Uri uri) {
  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'https' && scheme != appLinkScheme) return null;
  if (!hostedOrigins.contains('https://${uri.host.toLowerCase()}') || uri.userInfo.isNotEmpty || uri.hasPort) {
    return null;
  }
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.length < 2 || segments.length > 3 || segments.first != 'p') return null;
  final name = segments.skip(1).join('/');
  return _packageName.hasMatch(name) && name.length <= 214 ? name : null;
}

/// Old share links still work without the Go catalogue. An installed bundle
/// opens normally; otherwise give the person the package name for DSH Discover.
Future<bool> openMarketPluginLink(BuildContext context, Uri uri) async {
  final name = marketPluginLinkName(uri);
  if (name == null) return false;
  if (!context.mounted) return true;
  final installed = ProviderScope.containerOf(context, listen: false).read(installedPluginsProvider).value;
  final bundle = installed?.where((b) => b.name == name && (b.installed || b.optional)).firstOrNull;
  if (bundle != null) {
    unawaited(showBundleSheet(context, bundle));
  } else {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => PluginsScreen(initialTab: PluginsTab.market, discoverPackage: name),
        ),
      ),
    );
  }
  return true;
}

/// Registers `<share host>/p` with [router] (https and `dshgo://` alike).
/// [LinkHost] calls it. Returns the unregister function.
VoidCallback registerPluginLinks(LinkRouter router) {
  Future<bool> open(Uri uri) async {
    final context = router.context;
    if (context == null) return false;
    return openMarketPluginLink(context, uri);
  }

  final unregister = [
    for (final origin in hostedOrigins) router.registerLinkHandler('${Uri.parse(origin).host}/p', open),
  ];
  return () {
    for (final remove in unregister) {
      remove();
    }
  };
}
