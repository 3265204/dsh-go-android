import 'package:dsh_app/state/plugins/providers_state.dart';
import 'package:dsh_app/ui/providers/provider_form_page.dart';
import 'package:dsh_app/ui/providers/provider_model_page.dart';
import 'package:dsh_app/ui/providers/provider_widgets.dart';
import 'package:dsh_app/ui/shell/page_frame.dart';
import 'package:dsh_app/ui/theme/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the keyboard moves the save bar without rebuilding the model form', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        home: const ProviderModelPage(model: ProviderModelSpec(id: 'example')),
      ),
    );
    await tester.pumpAndSettle();
    final name = find.byType(TextField).first;
    await tester.tap(name);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    final bar = find.byType(FormBottomBar);
    final form = find.byType(AppPage);
    var previous = tester.widget(form);
    var builds = 0;
    for (final bottom in [50.0, 100.0, 150.0, 200.0, 250.0, 300.0, 250.0, 200.0, 150.0, 100.0, 50.0, 0.0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: bottom);
      await tester.pump();
      expect(tester.getBottomLeft(bar).dy, closeTo(844 - bottom, 0.01));
      final current = tester.widget(form);
      if (!identical(previous, current)) builds++;
      previous = current;
    }
    expect(builds, 0);
    await tester.enterText(name, 'Updated');
    await tester.pumpAndSettle();
    expect(find.text('Updated'), findsOneWidget);
  });

  testWidgets('a long model picker keeps its search and action visible above the keyboard', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 720);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showModelPicker(
                context,
                candidates: List.generate(100, (i) => DiscoveredModel(id: 'model-$i')),
                added: const {},
              ),
              child: const Text('Choose'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    await tester.tap(field);
    await tester.pumpAndSettle();
    final search = tester.widget(field);
    for (final bottom in [100.0, 200.0, 300.0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: bottom);
      await tester.pump();
      expect(tester.widget(field), same(search));
      expect(tester.getBottomLeft(find.byType(FilledButton)).dy, lessThanOrEqualTo(720 - bottom));
    }
    await tester.enterText(field, '99');
    await tester.pumpAndSettle();
    expect(find.text('model-99'), findsOneWidget);
    expect(find.text('model-0'), findsNothing);
  });
}
