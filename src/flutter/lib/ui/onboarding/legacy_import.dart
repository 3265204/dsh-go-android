import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../common/app_dialog.dart';
import 'onboarding_button.dart';

const _channel = MethodChannel('dsh/legacy-import');

/// A transfer started in DSH can arrive at the welcome screen or during setup.
/// Manual launches and ZIP files always use the regular import controls.
class LegacyHandoff extends StatefulWidget {
  const LegacyHandoff({super.key, required this.child});
  final Widget child;

  @override
  State<LegacyHandoff> createState() => _LegacyHandoffState();
}

class _LegacyHandoffState extends State<LegacyHandoff> with WidgetsBindingObserver {
  final dialog = GlobalKey<_ImportDialogState>();
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_check()));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_check());
  }

  Future<void> _check() async {
    if (!mounted || _checking || WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) return;
    _checking = true;
    try {
      final ready = await _channel.invokeMethod<bool>('takeHandoff');
      if (!mounted || ready != true) return;
      final current = dialog.currentState;
      if (current != null) {
        current.receive();
      } else {
        unawaited(
          showAppDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (_) => _ImportDialog(key: dialog, source: 'prepared', automatic: true),
          ),
        );
      }
    } on MissingPluginException {
      // Non-Android hosts do not accept migrations.
    } on PlatformException {
      // Manual import is still available.
    } finally {
      _checking = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Offered before first install, while there is no live home to overwrite.
class LegacyImport extends StatefulWidget {
  const LegacyImport({super.key, required this.onInstall, required this.installLabel});

  final VoidCallback onInstall;
  final String installLabel;

  @override
  State<LegacyImport> createState() => _LegacyImportState();
}

class _LegacyImportState extends State<LegacyImport> with WidgetsBindingObserver {
  String? _status;
  bool _current = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.isCurrentOf(context) ?? true;
    // An automatic import may have completed above this page.
    if (!_current && current && _status != 'done') {
      _status = null;
      unawaited(_probe());
    }
    _current = current;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _status != 'done') unawaited(_probe());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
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
    if (mounted && _status != 'done') setState(() => _status = status ?? 'missing');
  }

  Future<void> _show() async {
    final key = context.findAncestorStateOfType<_LegacyHandoffState>()?.dialog;
    final source = _status!;
    final imported = await showAppDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ImportDialog(key: key, source: source),
    );
    if (!mounted) return;
    if (imported == true) {
      setState(() => _status = 'done');
    } else {
      await _probe();
    }
  }

  bool get _available => const {'ready', 'prepared', 'signature', 'upgrade'}.contains(_status);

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
        if (_status == 'file') ...[
          const SizedBox(height: 12),
          onboardingButton(
            key: const ValueKey('import-legacy-home'),
            outlined: true,
            label: context.l10n.moveFromDsh,
            onPressed: _show,
          ),
        ],
      ],
    );
  }
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog({super.key, required this.source, this.automatic = false});
  final String source;
  final bool automatic;

  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> with WidgetsBindingObserver {
  bool _busy = false;
  bool _copying = false;
  String? _error;
  int? _files;

  late String _source = widget.source;
  bool _folder = false;
  String? _method;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.automatic) receive();
  }

  void receive() {
    if (_busy || _files != null) return;
    _source = 'prepared';
    _folder = false;
    unawaited(_pick('receive'));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_busy && _files == null) unawaited(_refresh());
  }

  Future<void> _refresh() async {
    try {
      final source = await _channel.invokeMethod<String>('status');
      if (mounted && !_busy && _files == null && source == 'prepared') {
        setState(() {
          _source = 'prepared';
          _folder = false;
          _error = null;
        });
      }
    } on PlatformException {
      // Keep the ZIP picker available when the other app is unavailable.
    } on MissingPluginException {
      return;
    }
  }

  Future<void> _pick(String method) async {
    if (_busy) return;
    _method = method;
    setState(() {
      _busy = true;
      _copying = false;
      _error = null;
    });
    _channel.setMethodCallHandler((call) async {
      if (mounted && call.method == 'copying') setState(() => _copying = true);
    });
    try {
      final files = await _channel.invokeMethod<int>(method);
      if (files != null && files > 0) {
        _files = files;
      } else {
        _error = 'empty';
      }
    } on PlatformException catch (e) {
      if (method == 'receive' && e.code != 'occupied') _source = 'ready';
      if (e.code != 'cancelled') {
        _error = e.code;
      } else if (method == 'receive') {
        _error = 'expired';
      }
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
    final error = switch (_source) {
      'upgrade' || 'signature' => _source,
      _ => _error,
    };
    final direct = _source == 'prepared' && !_folder;
    final message = switch (error) {
      'signature' => l.moveSignature,
      'upgrade' => l.moveUpgrade,
      'folder' => l.moveFolder,
      'occupied' => l.moveOccupied,
      'storage' => l.moveStorage,
      'changed' => l.moveChanged,
      'empty' => l.moveEmpty,
      'expired' => l.moveExpired,
      'invalid' => l.moveInvalidZip,
      null when _folder => l.moveFromDshHint,
      null when direct => l.moveReceiveHint,
      null => l.moveArchiveHint,
      _ => _folder ? l.moveFailed : l.moveArchiveFailed,
    };
    final finished = _files != null || error == 'occupied' || error == 'signature' || error == 'upgrade';
    final waiting = _copying || _method == 'receive'
        ? l.moveCopying
        : _folder
        ? l.movePick
        : l.movePickZip;
    return PopScope(
      canPop: !_busy && _files == null,
      child: AlertDialog(
        scrollable: true,
        title: Text(direct && _files == null ? l.moveReady : l.moveFromDsh),
        content: _busy
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [Text(waiting), const SizedBox(height: 16), const LinearProgressIndicator()],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _files == null
                        ? message
                        : _folder
                        ? l.moveDone(_files!)
                        : l.moveArchiveDone(_files!),
                  ),
                  if (!finished && !_folder) ...[
                    const SizedBox(height: 12),
                    Text(l.moveTrusted, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 20),
                    if (direct) ...[
                      FilledButton(
                        key: const ValueKey('receive-legacy-backup'),
                        onPressed: () => _pick('receive'),
                        child: Text(l.moveReceive),
                      ),
                      const SizedBox(height: 8),
                    ],
                    FilledButton.tonal(
                      key: const ValueKey('choose-legacy-zip'),
                      onPressed: () => _pick('importZip'),
                      child: Text(l.moveChooseZip),
                    ),
                    if (_source == 'ready')
                      TextButton(
                        key: const ValueKey('import-legacy-folder'),
                        onPressed: () => setState(() {
                          _folder = true;
                          _error = null;
                        }),
                        child: Text(l.moveFromFolder),
                      ),
                  ],
                ],
              ),
        actions: [
          if (!_busy)
            TextButton(
              onPressed: () => Navigator.pop(context, _files != null),
              child: Text(finished ? l.commonClose : l.commonCancel),
            ),
          if (_busy && _copying) TextButton(onPressed: _cancel, child: Text(l.commonCancel)),
          if (!_busy && !finished && _folder)
            FilledButton(
              key: const ValueKey('choose-legacy-home'),
              onPressed: () => _pick('pick'),
              child: Text(error == null ? l.movePick : l.commonRetry),
            ),
        ],
      ),
    );
  }
}
