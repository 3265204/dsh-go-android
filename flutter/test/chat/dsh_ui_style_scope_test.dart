import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/ui/chat/dsh_ui/dsh_ui_model.dart';
import 'package:dsh_app/ui/chat/dsh_ui/dsh_ui_plugin_styles.dart';
import 'package:dsh_app/ui/chat/dsh_ui/dsh_ui_style.dart';
import 'package:dsh_app/ui/chat/dsh_ui/dsh_ui_style_scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _node = DshUiText(path: 'root', text: 'Chart');
const _palette = DshUiPluginStyle(
  foreground: DshUiPluginPalette.ink,
  background: DshUiPluginPalette.surface,
  accent: DshUiColorPair(0x112233, 0x445566),
  muted: DshUiPluginPalette.muted,
  chartColors: [DshUiColorPair(0x214365, 0xABCDEF)],
  chartOther: DshUiColorPair(0x717273, 0x818283),
);
const _view = DshUiView(root: _node, version: 2, styles: {'root': _palette});

void main() {
  testWidgets('chart palettes match the renderer scope in both theme modes', (tester) async {
    for (final brightness in Brightness.values) {
      late List<Color> colors;
      late Color other;
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(brightness),
          theme: ThemeData(brightness: brightness),
          home: Scaffold(
            body: DshUiPluginStyles(
              boundary: false,
              view: _view,
              child: Builder(
                builder: (context) {
                  expect(DshUiStyleScope.maybeOf(context)?.view, same(_view));
                  expect(DshUiPluginStyles.viewOf(context), same(_view));
                  expect(DshUiPluginStyles.styleOf(context), same(_palette));
                  expect(context.dshUiCardSurface, Theme.of(context).colorScheme.surface);
                  colors = DshUiPalette.of(context);
                  other = DshUiPalette.other(context);
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ),
      );

      final dark = brightness == Brightness.dark;
      expect(colors, [Color(dark ? 0xFFABCDEF : 0xFF214365)]);
      expect(other, Color(dark ? 0xFF818283 : 0xFF717273));
    }
  });

  testWidgets('compact plugin chrome does not install full-card styling', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        theme: ThemeData(brightness: Brightness.light),
        home: Scaffold(
          body: DshUiPluginStyles(
            compact: true,
            view: _view,
            child: Builder(
              builder: (context) {
                expect(DshUiStyleScope.maybeOf(context), isNull);
                expect(DshUiPluginStyles.viewOf(context), isNull);
                expect(DshUiPalette.of(context), DshUiPalette.light);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('plugin-v2-attribution')), findsOneWidget);
  });

  testWidgets('a stable dependent rebuilds when only the inherited style changes', (tester) async {
    final style = ValueNotifier<DshUiPluginStyle?>(_palette);
    addTearDown(style.dispose);
    final observed = <DshUiPluginStyle?>[];
    await tester.pumpWidget(
      ValueListenableBuilder(
        valueListenable: style,
        child: Builder(
          builder: (context) {
            observed.add(DshUiStyleScope.maybeOf(context)?.style);
            return const SizedBox.shrink();
          },
        ),
        builder: (context, active, child) => DshUiStyleScope(view: _view, style: active, child: child!),
      ),
    );
    expect(observed, [_palette]);
    style.value = null;
    await tester.pump();
    expect(observed, [_palette, null]);
  });
}
