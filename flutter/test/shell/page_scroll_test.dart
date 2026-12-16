import 'package:dsh_app/ui/shell/page_frame.dart';
import 'package:dsh_app/ui/theme/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const hero = ValueKey('hero');
  const title = 'Settings';
  const content = SliverToBoxAdapter(child: SizedBox(height: 2000));

  Widget page({double? height}) => MaterialApp(
    theme: buildLightTheme(),
    home: AppPage(
      title: title,
      showLargeTitle: false,
      hero: height == null ? null : SizedBox(key: hero, height: height),
      slivers: const [content],
    ),
  );

  Future<void> scroll(WidgetTester tester, double offset) async {
    tester.widget<CustomScrollView>(find.byType(CustomScrollView)).controller!.jumpTo(offset);
    await tester.pump();
  }

  Opacity fade(WidgetTester tester, Finder target) =>
      tester.widget(find.ancestor(of: target, matching: find.byType(Opacity, skipOffstage: false)).first);

  testWidgets('scrolling past the header keeps all three fades idle until the user scrolls back', (tester) async {
    await tester.pumpWidget(page(height: 100));
    final targets = [find.byKey(hero, skipOffstage: false), find.byType(BackdropVeil), find.text(title)];
    List<Opacity> fades() => targets.map((target) => fade(tester, target)).toList();
    await scroll(tester, 80);
    var previous = fades();
    expect(previous.map((w) => w.opacity), [0, 1, 1]);
    var rebuilds = 0;
    for (var i = 1; i <= 24; i++) {
      await scroll(tester, 80 + i * 10.0);
      final next = fades();
      for (var j = 0; j < next.length; j++) {
        if (!identical(previous[j], next[j])) rebuilds++;
      }
      previous = next;
    }
    expect(rebuilds, 0);
    await scroll(tester, 50);
    expect(fades().map((w) => w.opacity), [closeTo(1 / 6, 0.001), 1, 0.5]);
    await scroll(tester, 0);
    expect(fades().map((w) => w.opacity), [1, 0, 0]);
  });

  testWidgets('short scrolls animate only active fades, including after a header resize', (tester) async {
    await tester.pumpWidget(page(height: 100));
    final bar = find.text(title);
    final veil = find.byType(BackdropVeil);
    final hidden = fade(tester, bar);
    await scroll(tester, 12);
    expect(fade(tester, bar), same(hidden));
    expect(fade(tester, veil).opacity, 0.5);
    await scroll(tester, 50);
    final opaque = fade(tester, veil);
    await scroll(tester, 55);
    expect(fade(tester, veil), same(opaque));
    expect(fade(tester, bar).opacity, 0.75);
    await tester.pumpWidget(page(height: 200));
    await tester.pump();
    expect(fade(tester, bar).opacity, 0);
    expect(fade(tester, find.byKey(hero, skipOffstage: false)).opacity, closeTo(1 - 55 / 120, 0.001));
    await tester.pumpWidget(page());
    await tester.pump();
    expect(fade(tester, bar).opacity, 1);
  });
}
