import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/session/sessions_state.dart' show currentSessionProvider;
import '../ui/share_hosted/hosted_link_host.dart' show registerHostedLinks;
import './link_router.dart';
import './page_links.dart' show pageLinkResolverProvider, registerPageLinks;
import './plugin_links.dart' show registerPluginLinks;
export './link_router.dart';

/// Mount once in the home route. Cold-start links wait for this context and are delivered once.
/// Register handlers during startup: after [LinkRouter.grace] unmatched links fail immediately.
/// The longest matching prefix wins; returning false or throwing reports a failed open.
class LinkHost extends ConsumerStatefulWidget {
  const LinkHost({super.key});

  @override
  ConsumerState<LinkHost> createState() => _LinkHostState();
}

class _LinkHostState extends ConsumerState<LinkHost> {
  late final LinkRouter _router;
  late final VoidCallback _offHosted;
  late final VoidCallback _offPlugins;
  late final VoidCallback _offPages;
  late final VoidCallback _offSocial;

  @override
  void initState() {
    super.initState();
    _router = ref.read(linkRouterProvider);
    _offSocial = () {};
    // Hosted conversation links: no feature page owns them, the replay opens.
    _offHosted = registerHostedLinks(_router);
    // A plugin's page in the official market: its detail sheet.
    _offPlugins = registerPluginLinks(_router);
    // `dshgo://open/<page>`: the guide's links to the app's own pages.
    _offPages = registerPageLinks(
      _router,
      session: () => ref.read(currentSessionProvider),
      page: ref.read(pageLinkResolverProvider),
    );
    // After the first frame: the home route is laid out before a sheet opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _router.attach(context, toast: _toast);
    });
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _offSocial();
    _offHosted();
    _offPlugins();
    _offPages();
    _router.detach(context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
