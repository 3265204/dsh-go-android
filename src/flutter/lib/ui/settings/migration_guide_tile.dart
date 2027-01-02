import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/l10n.dart';
import '../../update/update_config.dart' show githubReleasesPage;
import './settings_widgets.dart';

/// The transition build points users to the separate install without handing
/// the new package to Android's in-place updater.
class MigrationGuideTile extends StatelessWidget {
  const MigrationGuideTile({super.key});

  Future<void> _openReleases(BuildContext context) async {
    try {
      if (await launchUrl(githubReleasesPage, mode: LaunchMode.externalApplication)) return;
    } on Exception {
      // The instructions stay available without a browser.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.stateBrowserOpenFailed)));
    }
  }

  @override
  Widget build(BuildContext context) => SettingsTile(
    key: const ValueKey('migrate-to-minnow'),
    title: context.l10n.moveToMinnow,
    subtitle: context.l10n.moveToMinnowHint,
    onTap: () => _openReleases(context),
  );
}
