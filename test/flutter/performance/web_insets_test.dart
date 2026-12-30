import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_app/ui/web/web_view_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

class _Platform extends WebViewPlatform {
  int created = 0;
  late _Controller controller;
  late _Delegate delegate;
  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(PlatformNavigationDelegateCreationParams params) =>
      delegate = _Delegate(params);
  @override
  PlatformWebViewController createPlatformWebViewController(PlatformWebViewControllerCreationParams params) =>
      controller = _Controller(params);
  @override
  PlatformWebViewWidget createPlatformWebViewWidget(PlatformWebViewWidgetCreationParams params) {
    created++;
    return _View(params);
  }
}

class _Controller extends PlatformWebViewController {
  _Controller(super.params) : super.implementation();
  final pastes = <String>[];
  var blocked = Completer<void>();
  late JavaScriptChannelParams compose;
  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams channel) async {
    if (channel.name == 'DshAppCompose') compose = channel;
  }

  @override
  Future<void> runJavaScript(String script) async {
    if (!script.startsWith('window.__dshAppCompose &&')) return;
    pastes.add(script);
    await blocked.future;
  }

  @override
  Future<void> loadRequest(LoadRequestParams params) async {}
  @override
  Future<void> setBackgroundColor(Color color) async {}
  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}
  @override
  Future<void> setPlatformNavigationDelegate(PlatformNavigationDelegate handler) async {}
}

class _Delegate extends PlatformNavigationDelegate {
  _Delegate(super.params) : super.implementation();
  @override
  Future<void> setOnPageStarted(PageEventCallback callback) async {}
  @override
  Future<void> setOnPageFinished(PageEventCallback callback) async => finished = callback;
  late PageEventCallback finished;
  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback callback) async {}
  @override
  Future<void> setOnProgress(ProgressCallback callback) async {}
  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback callback) async {}
}

class _View extends PlatformWebViewWidget {
  _View(super.params) : super.implementation();
  @override
  Widget build(BuildContext context) => const SizedBox.expand(key: ValueKey('web'));
}

void main() {
  testWidgets('a share timing out behind a blocked paste never reaches the WebView', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final platform = _Platform();
    WebViewPlatform.instance = platform;
    final link = DshWebLink();
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMessageHandler('flutter/assets', (data) async {
      if (data == null || !utf8.decode(data.buffer.asUint8List()).startsWith('assets/web/')) return null;
      return ByteData.sublistView(Uint8List.fromList(utf8.encode('// test bridge')));
    });
    addTearDown(() => messenger.setMockMessageHandler('flutter/assets', null));
    final first = link.compose('first');
    final stale = link.compose('expired', timeout: const Duration(milliseconds: 100));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        home: WebViewPage(url: Uri.parse('https://example.invalid'), title: 'Web', link: link, dshWeb: true),
      ),
    );
    platform.delegate.finished('https://example.invalid');
    await tester.pump();
    final controller = platform.controller;
    expect(controller.pastes.single, contains('first'));
    await tester.pump(const Duration(milliseconds: 110));
    expect((await stale).text, isFalse);
    controller.blocked.complete();
    await tester.pump();
    controller.compose.onMessageReceived(const JavaScriptMessage(message: '{"requestId":"1","text":true}'));
    expect((await first).text, isTrue);
    expect(controller.pastes, hasLength(1));

    // The bridge is ready now, but even a stalled platform call has a deadline.
    controller.blocked = Completer<void>();
    WebComposeResult? result;
    unawaited(
      link.compose('slow', timeout: const Duration(milliseconds: 100)).then((value) {
        result = value;
      }),
    );
    await tester.pump(const Duration(milliseconds: 110));
    expect(result?.text, isFalse);
    controller.blocked.complete();
    await tester.pump();
  });

  testWidgets('keyboard animation reuses the platform widget and still resizes the webpage', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final platform = _Platform();
    WebViewPlatform.instance = platform;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        home: WebViewPage(url: Uri.parse('https://example.invalid'), title: 'Web'),
      ),
    );
    final view = find.byKey(const ValueKey('web'));
    final initial = tester.getSize(view).height;
    for (var i = 1; i <= 12; i++) {
      tester.view.viewInsets = FakeViewPadding(bottom: i * 20.0);
      await tester.pump(const Duration(milliseconds: 12));
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.getSize(view).height, initial - 240);
    expect(platform.created, 1);
  });
}
