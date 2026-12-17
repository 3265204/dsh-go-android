import 'package:dsh_app/ui/shell/home_shell.dart';
import 'package:dsh_app/ui/theme/theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('handling keyboard padding does not rebuild the home shell', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.viewPadding = const FakeViewPadding(bottom: 24);
    tester.view.padding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.reset);
    var builds = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildLightTheme(),
          home: HomeShell(
            chatBuilder: (_) {
              builds++;
              return Builder(builder: (context) => Text('IME: ${MediaQuery.viewInsetsOf(context).bottom}'));
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final original = builds;
    for (final inset in [8.0, 16.0, 24.0, 160.0, 240.0, 16.0, 8.0, 0.0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: inset);
      tester.view.padding = FakeViewPadding(bottom: (24.0 - inset).clamp(0.0, 24.0));
      await tester.pump();
      expect(find.text('IME: $inset'), findsOneWidget);
    }
    expect(builds - original, 0);
    tester.view.physicalSize = const Size(844, 390);
    tester.view.viewPadding = const FakeViewPadding(left: 24);
    tester.view.padding = const FakeViewPadding(left: 24);
    await tester.pumpAndSettle();
    expect(builds, greaterThan(original));
    expect(tester.getSize(find.text('IME: 0.0')).width, 844 - 48);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
