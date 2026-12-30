import 'package:dsh_app/ui/shell/home_shell.dart';
import 'package:dsh_app/ui/shell/quick_panel.dart';
import 'package:dsh_app/ui/shell/sessions_drawer.dart';
import 'package:dsh_app/ui/theme/theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final drawer = find.byType(SessionsDrawer);
final quickPanel = find.byType(QuickPanel);

Future<void> showShell(
  WidgetTester tester, {
  bool reduced = false,
  Widget? chat,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = reduced
      ? const Size(336, 720)
      : const Size(854, 480);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: buildLightTheme(),
        home: MediaQuery(
          data: MediaQueryData.fromView(tester.view)
              .copyWith(disableAnimations: reduced),
          child: HomeShell(
            chatBuilder: (open) =>
                chat ??
                GestureDetector(onTap: open, behavior: HitTestBehavior.opaque),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'landscape drawer tracks either direction, then completes a slow one-third pull',
    (tester) async {
      await showShell(tester);
      // 36dp starts inside the 68dp navigation rail, outside the chat column.
      final finger = await tester.startGesture(const Offset(36, 200));
      for (var i = 0; i < 16; i++) {
        await finger.moveBy(const Offset(10, 0));
        await tester.pump();
      }
      expect(tester.getRect(drawer).right, closeTo(160, 0.01));
      await finger.moveBy(const Offset(-40, 0));
      await tester.pump();
      expect(tester.getRect(drawer).right, closeTo(120, 0.01));
      await finger.up();
      await tester.pump();
      var edge = 120.0;
      var lastStep = double.infinity;
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final next = tester.getRect(drawer).right;
        expect(next - edge, inInclusiveRange(0.0, lastStep));
        lastStep = next - edge;
        edge = next;
      }
      expect(tester.getRect(drawer).left, 0);
      final back = await tester.startGesture(const Offset(620, 300));
      await back.moveBy(const Offset(-125, 0));
      await tester.pump();
      expect(tester.getRect(drawer).right, closeTo(235, 0.01));
      await back.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 64));
      expect(tester.getRect(drawer).right, lessThan(200));
      await tester.pump(const Duration(milliseconds: 96));
      expect(drawer, findsNothing);
      expect(quickPanel, findsNothing);
    },
  );

  testWidgets(
    'the last few pixels settle without a tail and a new swipe can interrupt',
    (tester) async {
      await showShell(tester);
      final finger = await tester.startGesture(const Offset(36, 200));
      await finger.moveBy(const Offset(350, 0));
      await tester.pump();
      expect(tester.getRect(drawer).right, closeTo(350, 0.01));
      await finger.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      expect(tester.getRect(drawer).left, 0);
      await tester.tapAt(const Offset(620, 300));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 48));
      final edge = tester.getRect(drawer).right;
      final reverse = await tester.startGesture(const Offset(550, 300));
      await reverse.moveBy(const Offset(62, 0));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getRect(drawer).right, closeTo(edge + 62, 0.01));
      await reverse.up();
      await tester.pumpAndSettle();
      expect(tester.getRect(drawer).left, 0);
    },
  );

  testWidgets(
    'a short flick opens, slight reverse drift on release keeps the drawer open',
    (tester) async {
      await showShell(tester);
      await tester.flingFrom(const Offset(105, 210), const Offset(65, 0), 950);
      await tester.pumpAndSettle();
      expect(tester.getRect(drawer).left, 0);
      await tester.flingFrom(const Offset(625, 210), const Offset(-38, 0), 125);
      await tester.pumpAndSettle();
      expect(tester.getRect(drawer).left, 0);
      await tester.tapAt(const Offset(625, 210));
      await tester.pumpAndSettle();
      expect(drawer, findsNothing);
    },
  );

  testWidgets(
    'diagonal scroll belongs to the list and left swipe still opens shortcuts',
    (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await showShell(
        tester,
        chat: ListView(
          controller: scroll,
          children: const [SizedBox(height: 1250)],
        ),
      );
      final finger = await tester.startGesture(const Offset(185, 363));
      for (var i = 0; i < 16; i++) {
        await finger.moveBy(const Offset(9, -14));
        await tester.pump();
      }
      await finger.up();
      await tester.pumpAndSettle();
      expect(scroll.offset, greaterThan(100));
      expect(drawer, findsNothing);
      await tester.flingFrom(const Offset(380, 245), const Offset(-85, 0), 900);
      await tester.pumpAndSettle();
      expect(quickPanel, findsOneWidget);
      expect(drawer, findsNothing);
    },
  );

  testWidgets(
    'narrow screen, no animations, system cancel and tap to open still work',
    (tester) async {
      await showShell(tester, reduced: true);
      final finger = await tester.startGesture(const Offset(74, 218));
      await finger.moveBy(const Offset(170, 0));
      await tester.pump();
      await finger.cancel();
      await tester.pump();
      expect(drawer, findsNothing);
      await tester.tapAt(const Offset(134, 372));
      await tester.pump();
      expect(tester.getRect(drawer).left, 0);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(drawer, findsNothing);
    },
  );
}
