import 'package:dsh_app/share_code/share_models.dart';
import 'package:dsh_app/state/content/artifacts.dart' show FilesChannel;
import 'package:dsh_app/ui/share/share_card.dart';
import 'package:dsh_app/ui/share/share_content.dart';
import 'package:dsh_app/ui/share_code/share_code_panel.dart';
import 'package:dsh_app/ui/share_code/share_out.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('plugin share retains link copying and image action without QR', (tester) async {
    const link = 'https://example.org/plugin';
    String? copied;
    var imageOpened = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          shareOutProvider.overrideWithValue(
            ShareOut(
              files: const FilesChannel(),
              copy: (value) async {
                copied = value;
              },
            ),
          ),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: Scaffold(
            body: ShareCodePanel(
              title: 'Weather',
              webLink: link,
              payload: const PluginShare(SharedPlugin(name: 'weather', source: PluginSourceKind.official)),
              onImage: () => imageOpened = true,
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('share-code-qr')), findsNothing);
    expect(find.byKey(const ValueKey('share-code-share')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('share-code-copy')));
    await tester.pump();
    expect(copied, link);
    await tester.tap(find.byKey(const ValueKey('share-code-image')));
    expect(imageOpened, isTrue);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('share image keeps its brand footer and omits QR across styles', (tester) async {
    for (final template in ShareTemplate.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          home: Scaffold(
            body: ShareCard(
              content: const ShareContent(blocks: []),
              template: template,
            ),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('share-footer')), findsOneWidget, reason: template.name);
      expect(find.byKey(const ValueKey('share-qr')), findsNothing, reason: template.name);
    }
  });
}
