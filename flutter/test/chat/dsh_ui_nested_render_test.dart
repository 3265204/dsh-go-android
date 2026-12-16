import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/ui/chat/dsh_ui/dsh_ui_block_primitives.dart';
import 'package:dsh_app/ui/chat/dsh_ui/dsh_ui_fullscreen.dart';
import 'package:dsh_app/ui/chat/dsh_ui/dsh_ui_model.dart';
import 'package:dsh_app/ui/chat/dsh_ui/dsh_ui_plugin.dart';
import 'package:dsh_app/ui/chat/dsh_ui/dsh_ui_plugin_styles.dart';
import 'package:dsh_app/ui/chat/dsh_ui/dsh_ui_widgets.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('styled layouts dispatch nested rows and retain the plugin action', (tester) async {
    const node = DshUiLayout(
      path: 'root',
      row: false,
      children: [
        DshUiLayout(
          path: 'nested',
          row: true,
          children: [
            DshUiText(path: 'message', text: 'Nested content'),
            DshUiControlContainer(
              path: 'grid',
              kind: 'grid',
              columns: 1,
              sections: [
                DshUiControlSection('', [
                  DshUiConfirm(path: 'confirmation', id: 'demo-confirm', confirmLabel: 'Continue demo'),
                ]),
              ],
            ),
          ],
        ),
      ],
    );
    const style = DshUiPluginStyle(
      foreground: DshUiPluginPalette.ink,
      background: DshUiPluginPalette.surface,
      accent: DshUiColorPair(0x112233, 0x445566),
      muted: DshUiPluginPalette.muted,
    );
    const view = DshUiView(root: node, version: 2, styles: {'root': style, 'nested': style});
    final actions = <PluginAction>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: Scaffold(
          body: DshUiPluginScope(
            onAction: (action) async {
              actions.add(action);
              return true;
            },
            child: const DshUiPluginStyles(
              boundary: false,
              view: view,
              child: DshUiNodeView(node: node),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Nested content'), findsOneWidget);
    expect(actions, isEmpty);
    await tester.tap(find.text('Continue demo'));
    await tester.pumpAndSettle();
    expect(actions.single.id, 'demo-confirm');
    expect(actions.single.args, {'confirmed': true});
  });

  testWidgets('fullscreen route renders a node through its supplied renderer', (tester) async {
    const node = DshUiText(path: 'standalone', text: 'Test content');
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => dshUiOpenFullscreen(
                context,
                node,
                title: 'Preview',
                renderNode: (child) => Text('Rendered: ${child.path}'),
              ),
              child: const Text('Open demo'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open demo'));
    await tester.pumpAndSettle();
    expect(find.text('Rendered: standalone'), findsOneWidget);
  });
}
