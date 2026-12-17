import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/ui/chat/dsh_ui/dsh_ui_app_prompts.dart';
import 'package:dsh_app/ui/chat/widgets/message_menu.dart';
import 'package:dsh_app/ui/common/app_sheet.dart';
import 'package:dsh_app/ui/engine_settings/field_sheets.dart';
import 'package:dsh_app/ui/theme/app_icons.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_app/ui/workspace/text_prompt.dart';
import 'package:dsh_app/ui_config/widgets/ui_config_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<BuildContext> _render(
  WidgetTester tester,
  Size size, {
  double scale = 2,
  bool dark = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? buildDarkTheme() : buildLightTheme(),
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: scale,
        maxScaleFactor: scale,
        child: child!,
      ),
      home: const Scaffold(),
    ),
  );
  return tester.element(find.byType(Scaffold));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  expect(finder.hitTestable(), findsOneWidget);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'a long plugin confirmation title scrolls in a short window; Back is not consent',
    (tester) async {
      final context = await _render(tester, const Size(480, 285), dark: false);
      final title = List.filled(12, 'Review this plugin request.').join(' ');
      const message = 'This is the request body that must also be readable.';
      final accepted = dshAppConfirm(context, title, message);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(message));
      await tester.pumpAndSettle();
      expect(find.text(message).hitTestable(), findsOneWidget);
      expect(find.text(appL10n.commonCancel).hitTestable(), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(await accepted, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a workspace prompt can submit with 200% text and the keyboard on a short display',
    (tester) async {
      final context = await _render(tester, const Size(640, 310));
      tester.view.viewInsets = const FakeViewPadding(bottom: 125);
      final result = showTextPrompt(
        context,
        title: 'Rename this workspace folder',
        caption: List.filled(
          8,
          'Folder names can contain letters, numbers and spaces.',
        ).join(' '),
      );
      await tester.pumpAndSettle();
      final input = find.byType(TextField);
      await tester.ensureVisible(input);
      await tester.enterText(input, ' New folder ');
      await tester.pumpAndSettle();
      await _tap(tester, find.text(appL10n.commonSave));
      expect(await result, 'New folder');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('buttons in a narrow field sheet can grow for wrapped labels', (
    tester,
  ) async {
    final context = await _render(tester, const Size(320, 620));
    const reset = ValueKey('sheet-reset');
    const save = ValueKey('sheet-save');
    final closed = showAppSheet<void>(
      context,
      isScrollControlled: true,
      builder: (sheet) => FieldSheetFrame(
        title: 'Editor',
        children: const [Text('Settings value')],
        actions: SheetActions(
          secondary: OutlinedButton(
            key: reset,
            onPressed: () {},
            child: const Text(
              'Restore original default setting',
              textAlign: TextAlign.center,
            ),
          ),
          primary: FilledButton(
            key: save,
            onPressed: () => Navigator.pop(sheet),
            child: const Text('Save'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final resetHeight = tester.getSize(find.byKey(reset)).height;
    expect(resetHeight, greaterThan(SheetActions.height));
    expect(tester.getSize(find.byKey(save)).height, resetHeight);
    await _tap(tester, find.byKey(save));
    await closed;
    expect(tester.takeException(), isNull);
  });

  testWidgets('the installation explanation and buttons fit a compact sheet', (
    tester,
  ) async {
    final context = await _render(tester, const Size(320, 255));
    final result = confirmUiSkillInstall(context);
    await tester.pumpAndSettle();
    expect(
      find.text(appL10n.shellInstallInterfaceSkillMessage),
      findsOneWidget,
    );
    await _tap(tester, find.text(appL10n.commonCancel));
    expect(await result, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a message plugin action runs only once its menu has fully closed',
    (tester) async {
      final context = await _render(tester, const Size(360, 680), scale: 1);
      var runs = 0;
      final closed = showMessageMenu(
        context,
        text: 'A message',
        actions: const [MessageAction.copy],
        extra: [
          MenuGroup(
            title: 'Plugin',
            items: [
              MenuItem(
                icon: AppIcons.plugin,
                label: 'Open plugin sheet',
                onTap: () => runs++,
              ),
            ],
          ),
        ],
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open plugin sheet'));
      await tester.pump();
      expect(runs, 0);
      await tester.pumpAndSettle();
      expect(await closed, isNull);
      expect(runs, 1);
    },
  );
}
