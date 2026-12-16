import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/settings_widgets.dart';
import '../theme/app_icons.dart';
import './hosted_links_page.dart';

// 「我的分享链接」 on 隐私与分享, with how many there are.

class HostedLinksSettingsTile extends ConsumerWidget {
  const HostedLinksSettingsTile({super.key, this.tint = 0, this.icon = true});

  /// The hub group's hue.
  final int tint;

  /// False on a secondary page: a plain row.
  final bool icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SettingsTile(
      icon: icon ? AppIcons.link : null,
      tint: tint,
      spot: SettingsIndex.entry(SettingsPageId.sharedLinks),
      onTap: () => Navigator.of(context).push(HostedLinksPage.route()));
  }
}
