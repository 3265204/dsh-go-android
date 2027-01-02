import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../state/settings/assistant_voice_model.dart';
import '../../update/downloader.dart';
import '../common/app_dialog.dart';
import '../theme/shapes.dart';
import 'settings_widgets.dart';

/// The same optional download during setup and afterwards. Only the explicit download button starts it.
class AssistantVoiceModelTile extends ConsumerWidget {
  const AssistantVoiceModelTile({super.key, required this.onboarding});

  final bool onboarding;

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(l10n.assistantVoiceModelDelete),
        content: Text(l10n.assistantVoiceModelDeleteBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(l10n.commonDelete)),
        ],
      ),
    );
    if (confirmed == true && context.mounted) await ref.read(assistantVoiceModelProvider.notifier).remove();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final model = ref.watch(assistantVoiceModelProvider).value;
    final controller = ref.read(assistantVoiceModelProvider.notifier);
    final phase = model?.phase;
    final progress = (model?.received ?? 0) / controller.total;
    final percent = (progress * 100).floor();
    final subtitle = switch (phase) {
      null || VoiceModelPhase.missing => l10n.assistantVoiceModelHint,
      VoiceModelPhase.downloading => l10n.updateDownloadingPercent(percent),
      VoiceModelPhase.verifying => l10n.updateVerifying,
      VoiceModelPhase.cancelling => l10n.statePluginCancelling,
      VoiceModelPhase.paused => l10n.assistantVoiceModelPaused(percent),
      VoiceModelPhase.ready => l10n.assistantVoiceModelReady,
      VoiceModelPhase.removing => l10n.catalogCordisRemoving,
      VoiceModelPhase.removeFailed => l10n.assistantVoiceModelDeleteFailed,
      VoiceModelPhase.failed => switch (model?.failure) {
        DownloadFailure.storage => l10n.updateStorageWriteFailedMessage,
        DownloadFailure.checksum => l10n.assistantVoiceModelInvalid,
        DownloadFailure.unavailable => l10n.updateDownloadUnavailable,
        _ => l10n.updateDownloadInterruptedMessage,
      },
    };
    final download = switch (phase) {
      VoiceModelPhase.missing => l10n.assistantVoiceModelDownload((controller.total / 1000000).ceil()),
      VoiceModelPhase.paused => l10n.assistantVoiceModelResume,
      VoiceModelPhase.failed => l10n.assistantVoiceModelRetry,
      _ => null,
    };
    final transferring = phase == VoiceModelPhase.downloading || phase == VoiceModelPhase.verifying;
    final removable =
        phase == VoiceModelPhase.ready ||
        phase == VoiceModelPhase.paused ||
        phase == VoiceModelPhase.removeFailed ||
        (phase == VoiceModelPhase.failed && progress > 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsTile(
          title: l10n.assistantVoiceModelTitle,
          spot: onboarding ? null : Spots.assistantVoice,
          subtitle: download == null ? subtitle : '$subtitle\n${l10n.assistantVoiceModeHint}',
        ),
        if (model != null && phase == VoiceModelPhase.ready) ...[
          SettingsSwitchTile(
            key: const ValueKey('assistant-voice-mode'),
            title: l10n.assistantVoiceMode,
            subtitle: '${l10n.assistantVoiceModeHint}\n${l10n.assistantVoiceModeManual}',
            value: model.voiceMode,
            onChanged: model.savingMode ? null : (value) => unawaited(controller.setVoiceMode(value)),
          ),
          if (model.modeFailed) SettingsTile(title: l10n.assistantVoiceModeFailed, danger: true),
        ],
        if (transferring)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SettingsMetrics.inset, vertical: AppSpace.xs),
            child: LinearProgressIndicator(value: progress),
          ),
        if (transferring || removable || download != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(SettingsMetrics.inset, 0, SettingsMetrics.inset, AppSpace.sm),
            child: Wrap(
              spacing: AppSpace.sm,
              alignment: WrapAlignment.end,
              children: [
                if (removable)
                  TextButton(
                    onPressed: model?.savingMode == true ? null : () => unawaited(_remove(context, ref)),
                    child: Text(l10n.commonDelete),
                  ),
                if (transferring) TextButton(onPressed: controller.cancel, child: Text(l10n.updateCancelDownload)),
                if (download != null)
                  FilledButton.tonal(onPressed: () => unawaited(controller.download()), child: Text(download)),
              ],
            ),
          ),
      ],
    );
  }
}
