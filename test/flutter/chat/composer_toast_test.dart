import 'package:dsh_app/ui/chat/composer_toast.dart';
import 'package:dsh_app/ui/common/brief_notice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final withAction in [false, true]) {
    testWidgets('composer toast floats above the composer under a fixed theme, action: $withAction', (tester) async {
      var returned = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.fixed)),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showComposerToast(
                  context,
                  'Inserted into composer',
                  composerHeight: 96,
                  actionLabel: withAction ? 'Return' : null,
                  onAction: () => returned = true,
                ),
                child: const Text('Insert'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Insert'));
      await tester.pumpAndSettle();

      final notice = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(notice.behavior, SnackBarBehavior.floating);
      expect(notice.margin, const EdgeInsets.fromLTRB(16, 0, 16, 104));
      expect(find.text('Inserted into composer'), findsOneWidget);

      if (withAction) {
        await tester.tap(find.text('Return'));
        expect(returned, isTrue);
      } else {
        await tester.tap(find.text('Inserted into composer'));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);
      }
    });
  }

  test('plain notices still follow the theme when no margin is requested', () {
    final notice = briefNoticeBar('Copied');
    expect(notice.behavior, isNull);
    expect(notice.margin, isNull);
  });
}
