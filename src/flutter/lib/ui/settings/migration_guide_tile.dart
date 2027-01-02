import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/l10n.dart';
import '../../state/engine/engine_control.dart';
import '../../update/update_config.dart' show githubReleasesPage;
import '../common/app_dialog.dart';
import '../onboarding/legacy_transfer_dialog.dart';
import '../onboarding/onboarding_button.dart';
import '../theme/app_icons.dart';
import './settings_widgets.dart';

const _channel = MethodChannel('dsh/legacy-import');

/// A prominent button in DSH settings, and a regular row in About and Local engine.
class MigrationGuideTile extends StatelessWidget {
  const MigrationGuideTile({super.key, this.primary = false});

  final bool primary;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    void show({bool direct = true}) => showAppDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ExportDialog(direct: direct),
    );
    if (!primary) {
      return SettingsTile(
        key: const ValueKey('migrate-to-minnow'),
        title: l.dshExportSend,
        subtitle: '${l.dshExportScope}\n${l.dshExportHint}',
        onTap: show,
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: SettingsMetrics.inset, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.dshExportScope, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 6),
          Text(l.dshExportHint, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('export-dsh-data'),
            icon: const Icon(AppIcons.share),
            label: Text(l.dshExportSend),
            onPressed: show,
          ),
          TextButton(
            key: const ValueKey('export-zip-options'),
            onPressed: () => show(direct: false),
            child: Text(l.dshExportSave),
          ),
        ],
      ),
    );
  }
}

enum _Progress { stopping, packing, publishing, saving }

class _ExportDialog extends StatefulWidget {
  const _ExportDialog({required this.direct});

  final bool direct;

  @override
  State<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<_ExportDialog> {
  late final AppLifecycleListener _lifecycle;
  bool? _canSend;
  _Progress? _progress;
  bool _cancelled = false;
  bool _restartFailed = false;
  bool _send = false;
  int? _files;
  String? _error;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_probe()));
    unawaited(_probe(start: widget.direct));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _probe({bool start = false}) async {
    if (_progress != null || (_files != null && _send)) return;
    var ready = false;
    try {
      ready = await _channel.invokeMethod<bool>('canSend') == true;
    } on Exception {
      // Saving a ZIP is still available without the receiving app.
    }
    if (!mounted || _progress != null || ModalRoute.of(context)?.isCurrent != true) return;
    setState(() => _canSend = ready);
    // Only the original tap can start a migration. Returning from a browser
    // or picker must never opt the user into a new transfer.
    if (start && ready) await _export(send: true);
  }

  Future<void> _openReleases() async {
    try {
      if (await launchUrl(githubReleasesPage, mode: LaunchMode.externalApplication)) return;
    } on Exception {
      // Keep the local ZIP option available without a browser.
    }
    if (mounted) setState(() => _error = 'browser');
  }

  Future<void> _openMinnow() async {
    try {
      if (await _channel.invokeMethod<bool>('openMinnow') == true) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          if (_restartFailed) {
            ScaffoldMessenger.maybeOf(context)
                ?.showSnackBar(SnackBar(content: Text(context.l10n.dshExportRestartFailed)));
          }
          Navigator.pop(context);
        }
        return;
      }
    } on Exception {
      // The user can still open Minnow manually.
    }
    if (mounted) setState(() => _error = 'open');
  }

  Future<void> _export({required bool send}) async {
    if (_progress != null) return;
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _progress = _Progress.stopping;
      _files = null;
      _send = send;
      _cancelled = false;
      _error = null;
    });
    var staged = false;
    try {
      final files = await EngineControl.exportLegacyData(container, () async {
        if (_cancelled || !mounted) throw PlatformException(code: 'cancelled');
        setState(() => _progress = _Progress.packing);
        final count = await _channel.invokeMethod<int>('export');
        staged = true;
        if (count == null || count < 1) throw PlatformException(code: 'empty');
        return count;
      }, onRestartFailed: () => _restartFailed = true);
      // A cancel can arrive as the archive finishes or while DSH restarts.
      if (_cancelled || !mounted) return;
      setState(() => _progress = send ? _Progress.publishing : _Progress.saving);
      // Native owns the archive from this point, including picker cancellation
      // and transfer failure. Never discard an already published backup.
      staged = false;
      if (send) {
        if (await _channel.invokeMethod<bool>('publish') != true) throw PlatformException(code: 'signature');
        _files = files;
        if (mounted) await _openMinnow();
      } else {
        if (await _channel.invokeMethod<bool>('save') != true) throw PlatformException(code: 'cancelled');
        _files = files;
      }
    } on PlatformException catch (e) {
      if (e.code != 'cancelled' && !_cancelled) _error = e.code;
      if (e.code == 'signature') _canSend = false;
    } on Exception {
      _error = 'failed';
    } finally {
      if (staged) {
        try {
          await _channel.invokeMethod<void>('discard');
        } on Exception {
          // Never replace the export error with a cache cleanup error.
        }
      }
      if (mounted) setState(() => _progress = null);
    }
  }

  Future<void> _cancel() async {
    if (_cancelled) return;
    setState(() => _cancelled = true);
    if (_progress != _Progress.packing) return;
    try {
      await _channel.invokeMethod<void>('cancel');
    } on Exception {
      // Even if writing finishes, _export will discard the unpublished copy.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final progress = _progress;
    final files = _files;
    final error = switch (_error) {
      'browser' => l.stateBrowserOpenFailed,
      'open' => l.dshExportOpenFailed,
      'signature' => l.dshExportSignature,
      'runtime_not_stopped' || 'busy' => l.dshExportBusy,
      'storage' => l.dshExportStorage,
      'changed' => l.dshExportChanged,
      'empty' => l.dshExportEmpty,
      'unreadable' => l.dshExportUnreadable,
      null => null,
      _ => l.dshExportFailed,
    };
    final canCancel = !_cancelled && (progress == _Progress.stopping || progress == _Progress.packing);
    final canRetry = files == null && error != null && _error != 'browser' && (!_send || _canSend == true);
    final warning = TextStyle(color: Theme.of(context).colorScheme.error);
    void close() => Navigator.pop(context);
    final canOpen = files != null && _canSend == true;
    final canTransfer = files == null && _canSend == true && widget.direct;
    final canSave = files == null || _send;
    final showDownload = _canSend == false;
    final downloadFirst = showDownload && widget.direct && files == null;
    Widget zip({bool secondary = false}) => onboardingButton(
      key: const ValueKey('export-to-zip'),
      label: canRetry && !_send ? l.commonRetry : l.dshExportSave,
      outlined: secondary,
      onPressed: () => _export(send: false),
    );
    final Widget? action;
    if (progress != null || _canSend == null) {
      action = canCancel || _canSend == null
          ? onboardingButton(label: l.commonCancel, outlined: true, onPressed: progress == null ? close : _cancel)
          : null;
    } else if (canOpen) {
      action = onboardingButton(label: l.dshExportOpen, onPressed: _openMinnow);
    } else if (canTransfer) {
      action = onboardingButton(
        key: const ValueKey('export-to-minnow'),
        label: canRetry && _send ? l.commonRetry : l.dshExportSend,
        onPressed: () => _export(send: true),
      );
    } else if (downloadFirst) {
      action = onboardingButton(label: l.dshExportDownload, onPressed: _openReleases);
    } else if (canSave) {
      action = zip();
    } else {
      action = onboardingButton(label: l.commonClose, onPressed: close);
    }
    return PopScope(
      canPop: progress == null,
      child: LegacyTransferDialog(
        title: l.dshExportTitle,
        busy: progress != null || _canSend == null,
        action: action,
        dismiss: progress == null && _canSend != null && (canOpen || canSave)
            ? TextButton(onPressed: close, child: Text(files == null ? l.commonCancel : l.commonClose))
            : null,
        children: [
          if (progress != null)
            Text(
              _cancelled
                  ? l.dshExportCancelling
                  : switch (progress) {
                      _Progress.stopping => l.dshExportStopping,
                      _Progress.packing => l.dshExportPacking,
                      _Progress.publishing => l.dshExportPublishing,
                      _Progress.saving => l.dshExportSaving,
                    },
            )
          else if (_canSend != null) ...[
            if (error != null) ...[Text(error, style: warning), const SizedBox(height: 12)],
            if (_restartFailed) ...[Text(l.dshExportRestartFailed, style: warning), const SizedBox(height: 12)],
            if (showDownload) ...[Text(l.dshExportMissing), const SizedBox(height: 12)],
            if (files != null) Text(_send ? l.dshExportSent(files) : l.dshExportSaved(files)),
            if (canSave) ...[
              if (files == null) Text(l.dshExportScope),
              const SizedBox(height: 8),
              Text(l.dshExportPrivacy, style: const TextStyle(fontWeight: FontWeight.w600)),
              if (canOpen || canTransfer || downloadFirst) ...[const SizedBox(height: 12), zip(secondary: true)],
            ],
            if (showDownload && !downloadFirst) TextButton(onPressed: _openReleases, child: Text(l.dshExportDownload)),
          ],
        ],
      ),
    );
  }
}
