import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/l10n.dart';
import '../theme/app_icons.dart';
import './settings_widgets.dart';

/// Android owns the assistant choice. Automatically attaching screenshots requires a separate opt-in.
class AssistantSettingsTile extends StatefulWidget {
  const AssistantSettingsTile({super.key, required this.tint});

  final int tint;

  @override
  State<AssistantSettingsTile> createState() => _AssistantSettingsTileState();
}

class _AssistantSettingsTileState extends State<AssistantSettingsTile> {
  static const _channel = MethodChannel('dsh/app');
  static const _attachScreenKey = 'assistant_attach_screen';
  late final AppLifecycleListener _lifecycle;
  bool _isDefault = false;
  bool _supportsScreenContext = false;
  bool _saving = false;
  bool? _attachScreen;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    unawaited(_refresh());
    unawaited(_loadAttachScreen());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<bool?> _invoke(String method) async {
    try {
      return await _channel.invokeMethod<bool>(method);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<void> _refresh() async {
    final selected = await _invoke('isDefaultAssistant') == true;
    if (mounted && selected != _isDefault) setState(() => _isDefault = selected);
  }

  Future<void> _open() async {
    if (await _invoke('openAssistantSettings') == true || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.hubSettingsAssistantFailed)));
  }

  Future<void> _loadAttachScreen() async {
    if (await _invoke('supportsAssistantScreenContext') != true || !mounted) return;
    await _attachScreenPreference();
  }

  Future<void> _attachScreenPreference({bool? save}) async {
    if (_saving) return;
    setState(() => _saving = true);
    bool? enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (save != null) {
        // The preferences cache changes before Android confirms the write.
        var saved = false;
        try {
          saved = await prefs.setBool(_attachScreenKey, save);
        } on Exception {
          // Read back the actual value below.
        }
        if (!saved) await prefs.reload();
      } else if (_supportsScreenContext) {
        await prefs.reload();
      }
      enabled = prefs.get(_attachScreenKey) == true;
    } on Exception {
      // An unreadable preference must not look like consent is off.
    }
    if (!mounted) return;
    setState(() {
      _supportsScreenContext = true;
      _saving = false;
      _attachScreen = enabled;
    });
    if (save != null && enabled != save) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.commonSaveFailedRetry)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final assistant = SettingsTile(
      icon: AppIcons.power,
      tint: widget.tint,
      spot: Spots.assistant,
      subtitle: _isDefault ? l10n.hubSettingsAssistantActive : l10n.hubSettingsAssistantHint,
      onTap: _open,
    );
    if (!_supportsScreenContext) return assistant;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        assistant,
        Divider(
          height: 1,
          thickness: 0.5,
          color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.65),
          indent: SettingsMetrics.inset,
          endIndent: SettingsMetrics.inset,
        ),
        if (_attachScreen case final value?)
          SettingsSwitchTile(
            icon: AppIcons.readScreen,
            tint: widget.tint,
            title: l10n.hubSettingsAssistantAttachScreen,
            subtitle: l10n.hubSettingsAssistantAttachScreenHint,
            value: value,
            onChanged: _saving ? null : (value) => unawaited(_attachScreenPreference(save: value)),
          )
        else
          SettingsTile(
            icon: AppIcons.readScreen,
            tint: widget.tint,
            title: l10n.hubSettingsAssistantAttachScreen,
            subtitle: l10n.hubSettingsAssistantAttachScreenUnavailable,
            onTap: _saving ? null : () => unawaited(_attachScreenPreference()),
          ),
      ],
    );
  }
}
