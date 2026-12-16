import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_app/ui/web/web_view_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

class _Platform extends WebViewPlatform {
  int created = 0;
  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(PlatformNavigationDelegateCreationParams params) =>
      _Delegate(params);
  @override
  PlatformWebViewController createPlatformWebViewController(PlatformWebViewControllerCreationParams params) =>
      _Controller(params);
  @override
  PlatformWebViewWidget createPlatformWebViewWidget(PlatformWebViewWidgetCreationParams params) {
    created++;
    return _View(params);
  }
}

class _Controller extends PlatformWebViewController {
  _Controller(super.params) : super.implementation();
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
  Future<void> setOnPageFinished(PageEventCallback callback) async {}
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
