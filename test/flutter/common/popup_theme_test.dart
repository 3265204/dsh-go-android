import 'package:dsh_app/ui/common/app_dialog.dart';
import 'package:dsh_app/ui/common/composer_popover.dart';
import 'package:dsh_app/ui/theme/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final pack in [null, ThemePack.paper]) {
    for (final dark in [false, true]) {
      test('popup tokens: ${pack?.id ?? "system"} ${dark ? "dark" : "light"}', () {
        final theme = dark ? buildDarkTheme(themePack: pack) : buildLightTheme(themePack: pack);
        final dialog = theme.dialogTheme;
        final sheet = theme.bottomSheetTheme;
        final popup = theme.popupMenuTheme;
        final menu = theme.menuTheme.style!;
        final scrim = theme.extension<DshSurfaces>()!.scrim;
        final radius = AppShape.xl * (pack?.shapes.cornerScale ?? 1);
        expect(dialog.constraints, const BoxConstraints(minWidth: 280, maxWidth: 560));
        expect((dialog.shape! as RoundedRectangleBorder).borderRadius, BorderRadius.circular(radius));
        expect(
          (sheet.shape! as RoundedRectangleBorder).borderRadius,
          BorderRadius.vertical(top: Radius.circular(radius)),
        );
        expect(dialog.barrierColor, scrim);
        expect(sheet.modalBarrierColor, scrim);
        expect(dialog.backgroundColor!.a, 1);
        expect(dialog.backgroundColor, popup.color);
        expect(menu.backgroundColor!.resolve({}), popup.color);
        expect(menu.shape!.resolve({}), popup.shape);
        expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
        expect(theme.snackBarTheme.insetPadding, isNotNull);
      });
    }
  }

  testWidgets('large text keeps actions accessible and a non-dismissible dialog returns its result', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final theme = buildDarkTheme();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.8), disableAnimations: true),
          child: child!,
        ),
        home: const Scaffold(
          body: ComposerPopover(label: 'Suggestions', child: Text('Item')),
        ),
      ),
    );
    final surface = tester.widget<Material>(
      find.descendant(of: find.byType(ComposerPopover), matching: find.byType(Material)),
    );
    expect(surface.color, theme.dialogTheme.backgroundColor);
    expect(surface.shape, theme.dialogTheme.shape);
    final result = showAppDialog<bool>(
      context: tester.element(find.byType(Scaffold)),
      barrierDismissible: false,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: const Text('Remove script?'),
        content: const Text('This change cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Remove')),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await result, isFalse);
  });
}
