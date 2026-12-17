import 'package:dsh_app/ui/theme/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const size = Size(390, 844);

  Future<List<List<Invocation>>> record(WidgetTester tester, ThemeData theme, {BackdropPicture? picture}) async {
    final bottomHeight = ValueNotifier(74.0);
    addTearDown(bottomHeight.dispose);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: AppBackdrop(
          picture: picture,
          child: Stack(
            fit: StackFit.expand,
            children: [
              BackdropVeil.top(height: 56, feather: 12),
              BackdropVeil(solidHeight: bottomHeight),
            ],
          ),
        ),
      ),
    );
    final paints = tester.widgetList<CustomPaint>(
      find.descendant(of: find.byType(AppBackdrop), matching: find.byType(CustomPaint)),
    );
    final calls = <List<Invocation>>[];
    for (final paint in paints) {
      final painter = paint.painter;
      if (painter == null) continue;
      final canvas = TestRecordingCanvas();
      painter.paint(canvas, size);
      calls.add(canvas.invocations.map((entry) => entry.invocation).toList());
    }
    expect(calls, hasLength(3));
    return calls;
  }

  for (final dark in [false, true]) {
    testWidgets('flat ${dark ? "dark" : "light"} surfaces need no offscreen veil', (tester) async {
      final theme = dark ? buildDarkTheme() : buildLightTheme();
      final calls = await record(tester, theme);
      for (final layer in calls) {
        expect(layer.map((op) => op.memberName), [#drawRect]);
      }
      final fill = calls[0].single.positionalArguments.last as Paint;
      expect(fill.color.toARGB32(), theme.colorScheme.surface.toARGB32());
      expect(fill.shader, isNull);
      for (final veil in calls.skip(1)) {
        expect((veil.single.positionalArguments.last as Paint).shader, isNotNull);
      }
      expect(calls[1].single.positionalArguments.first, const Rect.fromLTWH(0, 0, 390, 68));
      expect(calls[2].single.positionalArguments.first, const Rect.fromLTWH(0, 756, 390, 88));
    });
  }

  testWidgets('wallpaper remains the source of both feathered bands', (tester) async {
    final image = await tester.runAsync(() => createTestImage(width: 8, height: 8));
    addTearDown(image!.dispose);
    final calls = await record(tester, buildDarkTheme(), picture: BackdropPicture(image: image));
    for (final layer in calls) {
      final draw = layer.singleWhere((op) => op.memberName == #drawImageRect);
      expect(draw.positionalArguments.first, same(image));
    }
    for (final veil in calls.skip(1)) {
      expect(veil.map((op) => op.memberName), contains(#saveLayer));
    }
  });
}
