import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../state/chat/automatic_memory_store.dart';
import '../../state/settings/ai_personalization_prefs.dart';
import '../common/app_dialog.dart';
import '../common/brief_notice.dart';
import 'assistant_voice_model_tile.dart';
import 'settings_widgets.dart';

/// These choices can be changed after setup without running onboarding again.
class AiPersonalizationSection extends ConsumerStatefulWidget {
  const AiPersonalizationSection({super.key, this.onboarding = false});

  final bool onboarding;

  @override
  ConsumerState<AiPersonalizationSection> createState() => _AiPersonalizationSectionState();
}

class _AiPersonalizationSectionState extends ConsumerState<AiPersonalizationSection> {
  final _saving = <AiPersonalizationOption>{};
  bool _failed = false;
  bool _clearing = false;

  Future<void> _change(AiPersonalizationOption option, bool enabled) async {
    if (_saving.contains(option)) return;
    setState(() {
      _saving.add(option);
      _failed = false;
    });
    final saved = await ref.read(aiPersonalizationPrefsProvider.notifier).set(option, enabled);
    if (!mounted) return;
    setState(() {
      _saving.remove(option);
      _failed |= !saved;
    });
  }

  Future<void> _clearMemory() async {
    if (_clearing) return;
    setState(() => _clearing = true);
    try {
      final l10n = context.l10n;
      final confirmed = await showAppDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          scrollable: true,
          title: Text(l10n.crossChatMemoryClear),
          content: Text(l10n.crossChatMemoryClearBody),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog), child: Text(l10n.commonCancel)),
            FilledButton(onPressed: () => Navigator.pop(dialog, true), child: Text(l10n.commonDelete)),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      final cleared = await ref.read(automaticMemoryStoreProvider).clear();
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)
          ?.showBriefNotice(cleared ? l10n.crossChatMemoryCleared : l10n.crossChatMemoryClearFailed);
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final prefs = ref.watch(aiPersonalizationPrefsProvider);
    Widget toggle({
      required String key,
      required AiPersonalizationOption option,
      required String title,
      required String subtitle,
      required bool value,
      SettingSpot? spot,
    }) => SettingsSwitchTile(
      key: ValueKey(key),
      title: title,
      spot: widget.onboarding ? null : spot,
      subtitle: subtitle,
      value: value,
      onChanged: prefs.loaded && !_saving.contains(option) ? (on) => unawaited(_change(option, on)) : null,
    );
    return SettingsSection(
      margin: widget.onboarding ? EdgeInsets.zero : kSettingsGroupMargin,
      title: widget.onboarding ? null : l10n.aiPersonalizationTitle,
      children: [
        toggle(
          key: 'home-ai-suggestions',
          option: AiPersonalizationOption.homeSuggestions,
          title: l10n.homeAiSuggestionsTitle,
          spot: Spots.homeAiSuggestions,
          subtitle: l10n.homeAiSuggestionsHint,
          value: prefs.homeAiSuggestionsEnabled,
        ),
        toggle(
          key: 'context-optimization',
          option: AiPersonalizationOption.contextOptimization,
          title: l10n.contextOptimizationTitle,
          spot: Spots.contextOptimization,
          subtitle: l10n.contextOptimizationHint,
          value: prefs.contextOptimizationEnabled,
        ),
        toggle(
          key: 'cross-chat-memory',
          option: AiPersonalizationOption.crossChatMemory,
          title: l10n.crossChatMemoryTitle,
          spot: Spots.crossChatMemory,
          subtitle: l10n.crossChatMemoryHint,
          value: prefs.crossChatMemoryEnabled,
        ),
        if (prefs.crossChatMemoryEnabled)
          toggle(
            key: 'sensitive-memory-cloud',
            option: AiPersonalizationOption.sensitiveMemoryForCloud,
            title: l10n.sensitiveMemoryCloudTitle,
            subtitle: l10n.sensitiveMemoryCloudHint,
            value: prefs.allowSensitiveMemoryForCloud,
          ),
        AssistantVoiceModelTile(onboarding: widget.onboarding),
        if (!widget.onboarding)
          SettingsTile(
            title: l10n.crossChatMemoryClear,
            danger: true,
            onTap: _clearing ? null : () => unawaited(_clearMemory()),
          ),
        if (_failed) SettingsTile(title: l10n.aiPersonalizationSaveFailed, danger: true),
      ],
    );
  }
}
