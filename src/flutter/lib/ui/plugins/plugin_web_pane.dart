import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dsh_client/dsh_client.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../l10n/l10n.dart';
import '../../runtime/runtime_state.dart';
import '../../state/engine/connection_state.dart';
import '../../state/engine/hosts_state.dart';
import '../../state/plugins/plugin_web_index.dart';
import '../../state/plugins/plugins_state.dart';
import '../web/local_web_screen.dart';
import '../web/web_file_chooser.dart';
import '../web/web_navigation.dart';
import '../web/web_view_guard.dart';

final pluginRemovalPendingProvider = Provider.autoDispose<bool>((ref) {
  ref.watch(installedPluginsProvider);
  return ref.read(installedPluginsProvider.notifier).hasPendingRemovals;
});

/// A first Web login can refresh the host's connection and its bundle list.
/// Wait for a confirmed new graph before retiring this WebView. Otherwise
/// every new login triggers another login before the client can mount.
final pluginWebProvider = FutureProvider.autoDispose<PluginWebSession?>((ref) async {
  if (!Platform.isAndroid || !ref.watch(activeHostProvider).isLocal || ref.watch(localSafeModeProvider)) return null;
  if (ref.watch(pluginRemovalPendingProvider)) return null;
  final endpoint = ref.watch(
    localRuntimeProvider.select((s) => s.status.isRunning ? localWebUri(s.status.baseUrl!, s.status.token!) : null),
  );
  if (endpoint == null) return null;
  final client = ref.watch(activeConnectionProvider.select((c) => c.value?.client));
  if (client == null || !client.canReadWebBoot) return null;

  List<PluginBundle> current() {
    final host = ref.read(pluginHostProvider);
    if (host == null || !host.isLocal || host.safeMode || !identical(host.client, client)) return const [];
    return [
      for (final b in ref.read(installedPluginsProvider).value ?? const <PluginBundle>[])
        if (b.enabled && (b.installed || b.optional) && b.error == null) b,
    ];
  }

  final view = ref.read(pluginListViewProvider);
  final ready = view.authoritative && !view.readOnly;
  final enabled = ready ? current() : const <PluginBundle>[];
  final graph = pluginWebGraph(enabled);
  // A row switch updates the Web boot graph without changing its parent
  // bundle's name, version, enabled bit, or entry IDs.
  final changes = client.pluginManagerEvents.listen((event) {
    if (event is PluginManagerChangedEvent && event.reason == 'plugin' && ref.mounted) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(() => unawaited(changes.cancel()));
  ref.listen(pluginListViewProvider, (_, next) {
    if (next.authoritative && !next.readOnly && (!ready || pluginWebGraph(current()) != graph)) {
      ref.invalidateSelf();
    }
  });
  if (!ready) return null;
  final boot = await client.readWebBoot();
  if (!ref.mounted) return null;
  // DSH contributes built-in settings even with no third-party packages.
  if (boot?.entry('@deepseek-ai/dsh-client-ui-plugin-manager') == null) return null;
  final session = PluginWebSession._();
  ref.onDispose(session.dispose);
  try {
    await session._load(endpoint, enabled.map((b) => b.name).toSet());
  } on Object {
    session.dispose();
    rethrow;
  }
  return ref.mounted ? session : null;
}, retry: (_, _) => null);

/// Keep the WebView when a slow Host registers a new settings page.
final pluginWebIndexProvider = Provider.autoDispose<PluginWebIndex>((ref) {
  final state = ref.watch(pluginWebProvider);
  final session = state.isLoading ? null : state.asData?.value;
  if (session == null || session._dead) return const PluginWebIndex();
  void changed() => ref.invalidateSelf();
  session._index.addListener(changed);
  ref.onDispose(() => session._index.removeListener(changed));
  return session.index;
});

/// Names and versions identify the active UI graph independently of list order.
String pluginWebGraph(List<PluginBundle> bundles) => jsonEncode([
  for (final b in [...bundles]..sort((a, b) => a.name.compareTo(b.name)))
    [
      b.name,
      b.version,
      for (final row in b.rows) [row.entryId, row.moduleName],
    ],
]);

/// One WebView per live plugin directory. The channel accepts only a request
/// to re-read the directory and a size hint for the displayed form.
class PluginWebSession {
  PluginWebSession._();
  final _controller = WebViewController();
  late final _guard = WebViewGuard(onGone: (_) => _fail());
  late final _files = WebFileChooser(canChoose: () => _visible && !_dead);
  final _ready = Completer<PluginWebIndex?>();
  final _gone = ValueNotifier(false);
  int _loadId = 0;
  bool _dead = false;
  bool _visible = false;
  // A new tab can mount before Flutter disposes the previous detail pane.
  // Only the current owner may pause or replace the active page.
  Object? _owner;
  String? _inlineName;
  final _size = ValueNotifier<PluginPanelSize?>(null);
  final _index = ValueNotifier(const PluginWebIndex());
  PluginWebIndex get index => _index.value;
  Timer? _changed;
  Object? _lastRead;

  void _fail() {
    if (_dead) return;
    _gone.value = true;
    if (!_ready.isCompleted) _ready.complete(null);
  }

  Future<void> _load(Uri url, Set<String> enabled) async {
    await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    if (_dead) return;
    await _controller.addJavaScriptChannel(
      'DshPluginCatalog',
      onMessageReceived: (message) {
        if (_dead || _gone.value) return;
        if (message.message != 'changed') {
          final name = _inlineName;
          if (name == null || _owner == null) return;
          final size = pluginPanelSize(message.message, name);
          if (size != null) _size.value = size;
          return;
        }
        // A single describe can make multiple slots available at once.
        _changed?.cancel();
        _changed = Timer(const Duration(milliseconds: 120), () {
          if (!_dead && _ready.isCompleted) unawaited(_read(_loadId, enabled, update: true));
        });
      },
    );
    if (_dead) return;
    await _files.attach(_controller);
    await _controller.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: (request) => dshWebNavigation(url, request.url, true) == DshWebNavigation.stay
            ? NavigationDecision.navigate
            : NavigationDecision.prevent,
        onPageStarted: (_) {
          _loadId++;
          _files.invalidate();
          if (_ready.isCompleted) _fail();
        },
        onWebResourceError: (error) {
          if (error.isForMainFrame == true) _fail();
        },
        onPageFinished: (_) => unawaited(_read(++_loadId, enabled)),
      ),
    );
    if (_dead) return;
    await _guard.attach(_controller, dark: false, textZoom: 100);
    if (_dead) return;
    await _controller.loadRequest(url);
    final value = await _ready.future.timeout(
      const Duration(seconds: 20),
      onTimeout: () {
        _fail();
        return null;
      },
    );
    if (value == null || _dead) throw StateError('DSH plugin UI unavailable');
    final css = await rootBundle.loadString('assets/web/plugin_pane.css');
    if (_dead) return;
    await _controller.runJavaScript(
      'document.head.appendChild(document.createElement("style")).textContent = ${jsonEncode(css)};',
    );
    if (!_visible) await _guard.pause();
  }

  Future<void> _read(int id, Set<String> enabled, {bool update = false}) async {
    while (!_dead && !_gone.value && id == _loadId && (!_ready.isCompleted || update)) {
      try {
        final raw = await _controller.runJavaScriptReturningResult(
          'JSON.stringify(window.__dshAndroidPlugins?.inventory() ?? null)',
        );
        if (_dead || _gone.value || id != _loadId || _lastRead == raw) return;
        final result = PluginWebIndex.parse(raw, enabled);
        if (result != null) {
          _lastRead = raw;
          _index.value = result;
          if (!_ready.isCompleted) _ready.complete(result);
          return;
        }
      } on Object {
        // The sign-in handoff replaces the first document during a read.
      }
      if (update) return;
      await Future<void>.delayed(const Duration(milliseconds: 180));
    }
  }

  Future<bool> _show(Object owner, PluginWebPane pane) async {
    if (_dead || _gone.value) return false;
    final name = pane.name, tab = pane.tab, item = pane.item, row = pane.row;
    if (tab != null && !index.tabs.containsKey(tab) || item != null && !index.items.containsKey(item)) return false;
    if (name != null && !(row == null ? index.configs.contains(name) : index.hasRow(name, row))) return false;
    _owner = owner;
    _inlineName = row == null ? name : null;
    _visible = true;
    await _guard.resume();
    if (_dead || !identical(_owner, owner) || _gone.value) return false;
    final request = jsonEncode({'name': name, 'tab': tab, 'item': item, 'row': row, 'inline': true});
    return await _controller.runJavaScriptReturningResult('Boolean(window.__dshAndroidPlugins?.open($request))') ==
        true;
  }

  void _hide(Object owner, {bool release = false}) {
    if (_dead || !identical(_owner, owner)) return;
    if (release) _owner = null;
    _visible = false;
    _files.invalidate();
    if (!_dead && !_gone.value) unawaited(_guard.pause());
  }

  void dispose() {
    if (_dead) return;
    _dead = true;
    _changed?.cancel();
    _size.dispose();
    _index.dispose();
    if (!_ready.isCompleted) _ready.complete(null);
    _files.dispose();
    _guard.dispose();
    _gone.dispose();
    WebViewGuard.release(_controller);
  }
}

/// A package's own configuration or one of the registered Plugins tabs.
class PluginWebPane extends StatefulWidget {
  const PluginWebPane({super.key, required this.session, this.name, this.tab, this.item, this.row})
    : assert((name == null ? 0 : 1) + (tab == null ? 0 : 1) + (item == null ? 0 : 1) == 1),
      assert(row == null || name != null);

  final PluginWebSession session;
  final String? name;
  final String? tab;
  final String? item;
  final String? row;

  @override
  State<PluginWebPane> createState() => _PluginWebPaneState();
}

class _PluginWebPaneState extends State<PluginWebPane> {
  Object _owner = Object();
  late Future<bool> _opened;
  late final AppLifecycleListener _lifecycle;
  late double _panelLimit;

  ({double height, bool scrollable})? get _layout {
    final name = widget.name;
    if (name == null || widget.row != null) return null;
    return pluginPanelLayout(widget.session._size.value, name, _panelLimit);
  }

  // Android keeps the original platform surface when the form resizes. Check
  // on each pointer down so a dialog can take and return scrolling in place.
  late final _gestures = {
    Factory(() => EagerGestureRecognizer(allowedButtonsFilter: (_) => _layout?.scrollable ?? true)),
  };

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _pause, onShow: _resume);
    _open();
  }

  void _open() {
    _owner = Object();
    _opened = widget.session._show(_owner, widget);
  }

  void _pause() => widget.session._hide(_owner);

  void _resume() {
    final session = widget.session;
    if (session._dead ||
        !identical(session._owner, _owner) ||
        session._gone.value ||
        !TickerMode.valuesOf(context).enabled) {
      return;
    }
    session._visible = true;
    unawaited(session._guard.resume());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _panelLimit = (MediaQuery.sizeOf(context).height * .52).clamp(180.0, 460.0);
    final session = widget.session;
    if (session._dead || session._gone.value) return;
    if (TickerMode.valuesOf(context).enabled) {
      _resume();
    } else {
      _pause();
    }
    unawaited(session._guard.setDark(Theme.of(context).brightness == Brightness.dark));
    unawaited(session._guard.setTextZoom(MediaQuery.textScalerOf(context).scale(100).round().clamp(50, 300)));
  }

  @override
  void didUpdateWidget(covariant PluginWebPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session ||
        oldWidget.name != widget.name ||
        oldWidget.tab != widget.tab ||
        oldWidget.item != widget.item ||
        oldWidget.row != widget.row) {
      oldWidget.session._hide(_owner, release: true);
      _open();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    widget.session._hide(_owner, release: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final fallback = Center(child: Text(context.l10n.pluginsWebUnavailable));
    if (session._dead) return fallback;
    final contents = ValueListenableBuilder(
      valueListenable: session._gone,
      builder: (context, gone, _) => gone
          ? fallback
          : FutureBuilder(
              future: _opened,
              builder: (context, result) {
                if (result.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (result.data != true) return fallback;
                return Semantics(
                  container: true,
                  label: context.l10n.pluginsWebContent,
                  child: WebViewWidget(controller: session._controller, gestureRecognizers: _gestures),
                );
              },
            ),
    );
    if (widget.name == null || widget.row != null) return contents;
    return ValueListenableBuilder(
      valueListenable: session._size,
      builder: (context, _, child) => SizedBox(height: _layout!.height, child: child),
      child: contents,
    );
  }
}
