import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../common/app_dialog.dart';
import 'onboarding_button.dart';

const _channel = MethodChannel('dsh/legacy-import');

/// Offered before first install, while there is no live home to overwrite.
class LegacyImport extends StatefulWidget {
  const LegacyImport({super.key, required this.onInstall, required this.installLabel});

  final VoidCallback onInstall;
  final String installLabel;

  @override
  State<LegacyImport> createState() => _LegacyImportState();
}

class _LegacyImportState extends State<LegacyImport> {
  String? _status;

  @override
  void initState() {
    super.initState();
    unawaited(_probe());
  }

  Future<void> _probe() async {
    String? status;
    try {
      status = await _channel.invokeMethod<String>('status');
    } on MissingPluginException {
      // Not an Android install.
    } on PlatformException {
      // New installs can continue without another application.
    }
    if (mounted) setState(() => _status = status ?? 'missing');
  }

  Future<void> _show() async {
    final imported = await showAppDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ImportDialog(blocked: _status == 'ready' ? null : _status),
    );
    if (!mounted) return;
    if (imported == true) {
      setState(() => _status = 'done');
    } else if (_status == 'upgrade' || _status == 'signature') {
      await _probe();
    }
  }

  bool get _available => _status == 'ready' || _status == 'signature' || _status == 'upgrade';

  Future<void> _install() async {
    if (_available) {
      final l = context.l10n;
      final skip = await showAppDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(l.moveSkip),
          content: Text(l.moveSkipHint),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(l.commonBack)),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.commonContinue)),
          ],
        ),
      );
      if (!mounted || skip != true) return;
    }
    widget.onInstall();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_available) ...[
          onboardingButton(
            key: const ValueKey('import-legacy-home'),
            label: context.l10n.moveFromDsh,
            onPressed: _show,
          ),
          const SizedBox(height: 12),
        ],
        onboardingButton(
          key: const ValueKey('install-local-runtime'),
          outlined: _available,
          label: widget.installLabel,
          onPressed: _status == null ? null : _install,
        ),
      ],
    );
  }
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog({required this.blocked});
  final String? blocked;

  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  bool _busy = false;
  bool _copying = false;
  String? _error;
  int? _files;

  Future<void> _pick() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _copying = false;
      _error = null;
    });
    _channel.setMethodCallHandler((call) async {
      if (mounted && call.method == 'copying') setState(() => _copying = true);
    });
    try {
      final files = await _channel.invokeMethod<int>('pick');
      if (files != null && files > 0) {
        _files = files;
      } else {
        _error = 'empty';
      }
    } on PlatformException catch (e) {
      if (e.code != 'cancelled') _error = e.code;
    } on MissingPluginException {
      _error = 'unavailable';
    } finally {
      _channel.setMethodCallHandler(null);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    if (!_copying) return;
    setState(() => _copying = false);
    try {
      await _channel.invokeMethod<void>('cancel');
    } on PlatformException {
      if (mounted) setState(() => _copying = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final error = widget.blocked ?? _error;
    final message = switch (error) {
      'signature' => l.moveSignature,
      'upgrade' => l.moveUpgrade,
      'folder' => l.moveFolder,
      'occupied' => l.moveOccupied,
      'storage' => l.moveStorage,
      'changed' => l.moveChanged,
      'empty' => l.moveEmpty,
      null => l.moveFromDshHint,
      _ => l.moveFailed,
    };
    final finished = _files != null || error == 'occupied' || error == 'signature' || error == 'upgrade';
    return PopScope(
      canPop: !_busy && _files == null,
      child: AlertDialog(
        scrollable: true,
        title: Text(l.moveFromDsh),
        content: _busy
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_copying ? l.moveCopying : l.movePick),
                  const SizedBox(height: 16),
                  const LinearProgressIndicator(),
                ],
              )
            : Text(_files == null ? message : l.moveDone(_files!)),
        actions: [
          if (!_busy)
            TextButton(
              onPressed: () => Navigator.pop(context, _files != null),
              child: Text(finished ? l.commonClose : l.commonCancel),
            ),
          if (_busy && _copying) TextButton(onPressed: _cancel, child: Text(l.commonCancel)),
          if (!_busy && !finished)
            FilledButton(
              key: const ValueKey('choose-legacy-home'),
              onPressed: _pick,
              child: Text(error == null ? l.movePick : l.commonRetry),
            ),
        ],
      ),
    );
  }
}
