import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/l10n.dart';
import '../../state/account/app_info.dart';

import '../common/fade_in.dart';
import '../settings/settings_widgets.dart';
import '../theme/app_icons.dart';
import '../theme/theme.dart';
import './onboarding_scaffold.dart';

// First-launch and post-upgrade notice: direct users to this fork's downloads.

/// Full-screen official-channels and anti-tampering notice shown once on fresh
/// installs (right after the welcome screen) and once to existing users on
/// their first launch after upgrading.
class OfficialChannelsPage extends StatelessWidget {
  const OfficialChannelsPage({super.key, required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = DshColors.of(context);
    return OnboardingScaffold(
      showRuntime: false,
      children: [
        const Spacer(),
        FadeSlideIn(
          index: 0,
          child: OnboardingHeader(
            icon: AppIcons.securityWarning,
            iconBackground: colors.warningContainer,
            iconColor: colors.onWarningContainer,
            title: l10n.shellOfficialChannelsTitle,
            message: l10n.shellOfficialChannelsMessage,
          ),
        ),
        const SizedBox(height: 20),
        FadeSlideIn(
          index: 1,
          child: SettingsSection(
            margin: EdgeInsets.zero,
            title: l10n.shellOfficialDownloadSection,
            children: [
              _channelTile(
                context,
                key: 'official-channel-github',
                title: l10n.shellOfficialGithubRepo,
                subtitle: AppInfo.officialRepoHost,
                url: AppInfo.officialRepoUrl,
              ),
            ],
          ),
        ),
        const Spacer(flex: 2),
        const SizedBox(height: 20),
        FadeSlideIn(
          index: 2,
          child: FilledButton(
            key: const ValueKey('official-channels-continue'),
            onPressed: onContinue,
            child: Text(l10n.shellOfficialChannelsContinue, textAlign: TextAlign.center),
          ),
        ),
      ],
    );
  }

  Widget _channelTile(
    BuildContext context, {
    required String key,
    required String title,
    required String subtitle,
    required String url,
  }) => Semantics(
    link: true,
    child: SettingsTile(
      key: ValueKey(key),
      title: title,
      subtitle: subtitle,
      trailing: Icon(AppIcons.openExternal, size: 18, color: DshColors.of(context).textTertiary),
      onTap: () => unawaited(_openChannel(context, Uri.parse(url))),
    ),
  );

  Future<void> _openChannel(BuildContext context, Uri url) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Fall back to copying the URL when no browser can open it.
    }
    var copied = true;
    try {
      await Clipboard.setData(ClipboardData(text: url.toString()));
    } catch (_) {
      copied = false;
    }
    if (messenger?.mounted ?? false) {
      messenger!.showSnackBar(
        SnackBar(content: Text(copied ? l10n.shellBrowserUrlCopied : l10n.stateBrowserOpenFailed)),
      );
    }
  }
}
