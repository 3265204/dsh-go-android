import 'package:flutter/services.dart' show appBuildName, appBuildNumber;

import '../../l10n/l10n.dart';
import '../../update/update_config.dart' show legacyBuild, updateRepo;

/// Android supplies the selected package's version to both the manifest and Flutter.
abstract final class AppInfo {
  static const version = appBuildName == null
      ? String.fromEnvironment('DSH_APP_VERSION', defaultValue: '0.0.0')
      : appBuildNumber == null
      ? '$appBuildName'
      : '$appBuildName+$appBuildNumber';

  /// "1.0.0 (1)" for display.
  static String get displayVersion {
    final parts = version.split('+');
    return parts.length == 2 ? '${parts[0]} (${parts[1]})' : version;
  }

  /// The last in-place update for dsh.go.android. Its version is independent of Minnow.
  static const legacy = legacyBuild;
  static const _track = String.fromEnvironment('DSH_APP_TRACK', defaultValue: 'main');

  /// The current track's name in the app language, matching Android's localized label.
  static String get name => legacy
      ? 'DSH'
      : switch (_track) {
          'test' => appL10n.appBrandDev,
          'run' => appL10n.appBrandRun,
          _ => appL10n.appBrandName,
        };

  /// MediaStore paths are independent of the app language.
  static const albumName = legacy
      ? 'DSH for Android'
      : _track == 'test'
      ? 'Minnow Dev'
      : (_track == 'run' ? 'Minnow Run' : 'Minnow');

  /// The in-app wordmark: the drawer's lockup, the welcome page and the brand mark's
  /// spoken label.
  static String get wordmark => name;

  /// Required wording: the app is built on DSH but is not an official DeepSeek product.
  /// Shown on the About and licence pages.
  static String get disclaimer => appL10n.stateAppDisclaimer;

  /// The line under the brand mark on the welcome and About pages.
  static String get slogan => appL10n.appSlogan;

  /// Download channel for this Android fork.
  static const officialRepo = updateRepo;
  static const officialRepoHost = 'github.com/$officialRepo';
  static const officialRepoUrl = 'https://github.com/$officialRepo';

  static const deepseekPlatform = 'https://platform.deepseek.com/api_keys';
}
