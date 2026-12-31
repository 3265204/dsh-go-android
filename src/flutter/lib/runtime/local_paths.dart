import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Node and Flutter use the same app-private directory. Keep its on-disk name
/// stable across upgrades and resolve it for the current Android user.
class LocalPaths {
  LocalPaths._();

  static String? _root;
  static String? get root => _root;
  static String get home => '${_root ?? ''}/root';
  static String get workspace => '$home/workspace';

  static Future<void> load({Future<Directory> Function() supportDirectory = getApplicationSupportDirectory}) async {
    final dir = await supportDirectory();
    if (!dir.isAbsolute || dir.path == '/') throw StateError('Invalid Android files directory');
    _root = '${dir.path}/runtime/rootfs';
  }

  @visibleForTesting
  static set debugRoot(String? root) => _root = root;
}
