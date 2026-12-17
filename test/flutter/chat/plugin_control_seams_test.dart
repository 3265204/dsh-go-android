import 'package:dsh_app/ui/chat/dsh_ui/dsh_ui_plugin_controls_scope.dart';
import 'package:dsh_app/ui/chat/dsh_ui/dsh_ui_plugin_controls_state.dart';
import 'package:dsh_app/ui/chat/dsh_ui/dsh_ui_plugin_row.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('constraint solver retains columns at the exact minimum width', () {
    int fit(double width, {int count = 3}) => dshUiFitColumns(count: count, columns: 3, width: width, minimum: 100);
    expect(fit(316), 3);
    expect(fit(315), 2);
    expect(fit(207), 1);
    expect(fit(1000, count: 2), 2);
    expect(fit(10, count: 0), 1);
  });

  testWidgets('plugin controls expose their own draft controller through scope', (tester) async {
    final first = PluginDraftController(data: 'first');
    final next = PluginDraftController(data: 'next');
    addTearDown(first.dispose);
    addTearDown(next.dispose);
    Widget shell(PluginDraftController controller) => MaterialApp(
      home: PluginControlsScope(
        controller: controller,
        child: Builder(builder: (context) => Text(PluginControlsScope.maybeOf(context)?.data as String? ?? 'absent')),
      ),
    );

    await tester.pumpWidget(shell(first));
    expect(find.text('first'), findsOneWidget);
    await tester.pumpWidget(shell(next));
    expect(find.text('next'), findsOneWidget);
    expect(find.text('first'), findsNothing);
  });
}
