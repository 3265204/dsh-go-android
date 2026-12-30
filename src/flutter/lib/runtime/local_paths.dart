import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

// Session directories and tool paths must use the engine's namespace.
// A Linux guest sees /root. A native host provides the physical prefix.

class LocalPaths {
  LocalPaths._();

  static String? _root;

  /// Native engines use a physical root. A Linux guest uses its own namespace.
  static String? get root => _root;

  /// Whether the engine sees real paths and has no guest around it.
  static bool get noGuest => _root != null;

  /// Home of the engine's user.
  static String get home => '${_root ?? ''}/root';

  /// Default working directory for sessions created on the phone.
  static String get workspace => '$home/workspace';

  /// Read the runtime path before creating a session. Android returns null for a Linux guest.
  static Future<void> load({bool? ohos, MethodChannel channel = const MethodChannel('dsh/runtime')}) async {
    if (!(ohos ?? (Platform.isAndroid || Platform.operatingSystem == 'ohos' || Platform.isIOS))) return;
    try {
      final root = await channel.invokeMethod<String>('guestRoot');
      if (root != null && root.startsWith('/')) _root = root;
    } on PlatformException {
      // The native side couldn't say.
    } on MissingPluginException {
      // No native side.
    }
  }

  @visibleForTesting
  static set debugRoot(String? root) => _root = root;
}
