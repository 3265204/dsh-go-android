import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_app/ui/chat/dsh_ui/dsh_ui_block.dart';
import 'package:dsh_app/ui/chat/render/code_block.dart';
import 'package:dsh_app/ui/chat/render/markdown_body.dart';
import 'package:dsh_app/ui/chat/render/markdown_rich_fences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const source = '```dsh-ui\nnot-json\n```';
  Widget render({required bool rich}) {
    final app = MaterialApp(
      theme: buildLightTheme(),
      localizationsDelegates: L10n.localizationsDelegates,
      supportedLocales: L10n.supportedLocales,
      home: const Scaffold(body: MarkdownBody(text: source)),
    );
    return ProviderScope(child: rich ? MarkdownRichFences(child: app) : app);
  }

  testWidgets('app routes keep the genuine native fenced-card renderer', (tester) async {
    await tester.pumpWidget(render(rich: true));
    await tester.pumpAndSettle();
    final rendered = tester.widget<DshUiBlock>(find.byType(DshUiBlock));
    expect(rendered.source.trim(), 'not-json');
    expect(rendered.closed, isTrue);
    expect(rendered.streaming, isFalse);
  });

  testWidgets('standalone Markdown falls back to source without a rich renderer', (tester) async {
    await tester.pumpWidget(render(rich: false));
    await tester.pumpAndSettle();
    expect(find.byType(DshUiBlock), findsNothing);
    expect(find.byType(CodeBlock), findsOneWidget);
  });
}
