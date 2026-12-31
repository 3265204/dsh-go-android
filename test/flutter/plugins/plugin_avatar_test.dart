import 'dart:convert';

import 'package:dsh_app/ui/plugins/plugin_widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

String svg(String text) => 'data:image/svg+xml;base64,${base64Encode(utf8.encode(text))}';

Future<BytesLoader> display(WidgetTester tester, {String? icon, PluginArtwork artwork = PluginArtwork.plugin}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Center(
        child: PluginAvatar(name: 'dsh-android-example', title: 'Demo', icon: icon, size: 24, artwork: artwork),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  expect(tester.getSize(find.byType(PluginAvatar)), const Size.square(24));
  expect(find.text('D'), findsNothing);
  return tester.widget<SvgPicture>(find.byType(SvgPicture)).bytesLoader;
}

void main() {
  testWidgets('package SVG metadata takes priority over default artwork', (tester) async {
    final icon = svg(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 36 36">'
      '<rect x="4" y="4" width="28" height="28" fill="#658eff"/></svg>',
    );
    expect(await display(tester, icon: icon), isA<SvgBytesLoader>());
  });

  testWidgets('missing, malformed or non-static artwork uses a local plugin icon', (tester) async {
    for (final icon in [
      null,
      'data:image/svg+xml;base64,?!',
      svg('<svg>'),
      svg('<svg><image href="https://example.invalid/icon"/></svg>'),
      svg('<svg><foreignObject/></svg>'),
      svg('<svg>${' ' * (256 * 1024)}</svg>'),
      'file:///icon.svg',
    ]) {
      final loader = await display(tester, icon: icon);
      expect((loader as SvgAssetLoader).assetName, 'assets/plugins/plugin.svg');
    }
  });

  testWidgets('built-in artwork is local and an unknown ID never becomes an asset path', (tester) async {
    for (final id in ['subagent', 'web-search', 'agent-loop', 'shell', '../unknown']) {
      final loader = await display(tester, artwork: PluginArtwork.builtin(id));
      expect((loader as SvgAssetLoader).assetName, 'assets/plugins/${id.startsWith('.') ? "plugin" : id}.svg');
    }
  });
}
