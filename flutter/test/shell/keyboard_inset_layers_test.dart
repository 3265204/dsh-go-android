import 'package:dsh_app/app.dart';
import 'package:dsh_app/ui/onboarding/api_key_page.dart';
import 'package:dsh_app/ui/shell/page_frame.dart';
import 'package:dsh_app/ui/theme/theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('keyboard insets reach the route without recreating the global app layers', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(
      ProviderScope(
        child: DshApp(home: Builder(builder: (context) => Text('Inset: ${MediaQuery.viewInsetsOf(context).bottom}'))),
      ),
    );
    await tester.pumpAndSettle();
    final scope = find.byType(AppMotionScope);
    final original = tester.widget(scope);

    for (final bottom in [80.0, 160.0, 240.0, 0.0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: bottom);
      await tester.pump();
      expect(find.text('Inset: $bottom'), findsOneWidget);
      expect(tester.widget(scope), same(original));
    }
  });

  testWidgets('API key field cursor moves without rebuilding the settings form', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: buildLightTheme(), home: const ApiKeyPage(onboarding: false)),
      ),
    );
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    final page = find.byType(AppPage);
    final controller = tester.widget<TextField>(field).controller!;
    final blank = tester.widget(page);

    await tester.enterText(field, 'sk-test-example');
    await tester.pump();
    final filled = tester.widget(page);
    expect(filled, isNot(same(blank)));
    controller.selection = const TextSelection.collapsed(offset: 2);
    await tester.pump();

    expect(controller.text, 'sk-test-example');
    expect(tester.widget(page), same(filled));
  });
}
