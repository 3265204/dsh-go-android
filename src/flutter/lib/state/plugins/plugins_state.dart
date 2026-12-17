import 'dart:async';
import 'dart:math';

import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener, AppLifecycleState, WidgetsBinding;

import '../../l10n/l10n.dart';
import '../../runtime/runtime_state.dart';
import '../../share_code/share_net.dart';
import '../core/android_features.dart';
import '../engine/connection_state.dart';
import './recognition_filter.dart';
export './bundle_group.dart';
import '../session/read_list_cache.dart';
import '../session/read_list_identity.dart';
import '../engine/runtime_capabilities_state.dart';
import '../engine/engine_error_text.dart';
import '../engine/hosts_state.dart';
part './installed_plugins.dart';
part './plugin_failures.dart';
part './plugin_install_queue.dart';

typedef NpmIntegrityReader = Future<String?> Function(String name, String version);

/// Read npm's `dist.integrity` for `name@version` through the configured registry client.
///
/// The host can't be asked: `pluginManager/inspect` and the install result
/// carry no integrity, and pnpm checks the tarball against whichever
/// registry the host uses without saying what it saw. So this proves the
/// registry serves the expected version, not the host's download.
final npmIntegrityProvider = Provider<NpmIntegrityReader>((ref) {
  final net = ref.watch(shareNetProvider);
  return (name, version) async =>
      (await net.npmFacts(name, version).timeout(const Duration(seconds: 10), onTimeout: () => null))?.integrity;
});

/// Profile `dsh web` runs with; the app starts every host it drives that way.
const pluginProfile = 'web';

/// Install command for hosts the app cannot install on (relay).
String pluginInstallCommand(String spec) => 'dsh plugin --profile $pluginProfile add $spec';
