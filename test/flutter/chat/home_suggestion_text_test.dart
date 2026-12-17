import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/ui/chat/empty_actions.dart';
import 'package:dsh_app/ui/chat/empty_state.dart';
import 'package:dsh_app/ui/chat/empty_suggestions.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const hint = 'AI 建议，点按填入，不会发送';
  const draft = '能不能帮我看一下打包脚本为什么没有保存符号文件，然后把复现步骤整理出来，顺便告诉我如何在新版本里确认这个问题已经修复？';
  final items = startPageSuggestions(
    recent: [],
    generated: [
      (title: '检查打包脚本', prompt: draft),
      (title: '验证发布包', prompt: '这个发布包要怎么检查签名和版本号？'),
    ],
    aiHint: hint,
  );

  for (final variant in [
    (360.0, 1.0, false),
    (320.0, 1.8, true),
    (320.0, 2.0, false),
  ]) {
    final (width, scale, dark) = variant;
    testWidgets(
      'home previews show the full question at ${width}dp, ${scale}×, dark=$dark',
      (tester) async {
        tester.view.physicalSize = Size(width, 580);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        ChatSuggestion? picked;
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: dark ? buildDarkTheme() : buildLightTheme(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: ChatEmptyState(
                    connected: true,
                    onSuggestion: (value) => picked = value,
                    suggestions: items,
                    tips: const [],
                    now: DateTime(2026, 12, 17, 17),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final question = find.text(draft);
        expect(question, findsOneWidget);
        expect(find.text('检查打包脚本'), findsNothing);
        final text = tester.renderObject<RenderParagraph>(question);
        expect(text.didExceedMaxLines, false);
        expect(text.size.width, greaterThan(width / 2));
        expect(
          text
              .getBoxesForSelection(
                const TextSelection(baseOffset: 0, extentOffset: draft.length),
              )
              .length,
          greaterThan(1),
        );
        expect(find.text(hint), findsNothing);
        final semantics = tester.ensureSemantics();
        expect(tester.getSemantics(question).getSemanticsData().hint, hint);
        semantics.dispose();
        final cards = find.byType(SuggestionCard);
        expect(
          tester.getTopLeft(cards.at(1)).dx,
          tester.getTopLeft(cards.first).dx,
        );
        expect(
          tester.getTopLeft(cards.at(1)).dy,
          greaterThan(tester.getTopLeft(cards.first).dy),
        );
        await tester.ensureVisible(cards.first);
        await tester.tap(question);
        await tester.pump();
        expect(picked?.prompt, draft);
      },
    );
  }
  Future<void> pumpEnglish(
    WidgetTester tester, {
    required List<ChatSuggestion> items,
    required ValueChanged<ChatSuggestion> onSuggestion,
    required double width,
    required double scale,
    bool dark = false,
  }) async {
    final earlier = AppLocale.current;
    AppLocale.use(AppLocale.en);
    addTearDown(() => AppLocale.use(earlier));
    tester.view.physicalSize = Size(width, 650);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: AppLocale.en,
          supportedLocales: AppLocale.supported,
          localizationsDelegates: L10n.localizationsDelegates,
          theme: dark ? buildDarkTheme() : buildLightTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ChatEmptyState(
                connected: true,
                onSuggestion: onSuggestion,
                suggestions: items,
                workspace:
                    'Mobile release validation and accessibility workspace',
                onWorkspace: () {},
                options: SetupItem(
                  icon: defaultSuggestions.first.icon,
                  label: 'Workspace and conversation permission settings',
                  semanticsLabel:
                      'Workspace and conversation permission settings',
                  onTap: () {},
                ),
                tips: const [],
                now: DateTime(2026, 12, 17, 17),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void expectUnclipped(WidgetTester tester, String text) {
    final found = find.text(text);
    expect(found, findsOneWidget, reason: text);
    expect(
      tester.renderObject<RenderParagraph>(found).didExceedMaxLines,
      false,
      reason: text,
    );
  }

  testWidgets(
    'English and mixed-script drafts, English copy and workspace labels remain readable at 200%',
    (tester) async {
      const english =
          'Can you compare the Python packaging steps, explain why release signing failed, and give me a checklist for verifying the next build?';
      const mixed =
          'Check Flutter 3.0: 中文诊断、le résumé, 日本語, العربية, 🧪, and SHA256ChecksumWithoutBreaks01234567890123456789.';
      final l10n = lookupL10n(AppLocale.en);
      ChatSuggestion? picked;
      await pumpEnglish(
        tester,
        items: startPageSuggestions(
          recent: [],
          generated: [
            (title: 'Check signing', prompt: english),
            (title: 'Review diagnostics', prompt: mixed),
          ],
          aiHint: l10n.viewAiSuggestionHint,
        ),
        onSuggestion: (item) => picked = item,
        width: 320,
        scale: 2,
        dark: true,
      );
      expect(tester.takeException(), isNull);
      expectUnclipped(tester, english);
      expectUnclipped(tester, mixed);
      expectUnclipped(tester, l10n.viewEmptySubtitle);
      expectUnclipped(
        tester,
        l10n.viewEmptyWorkspace(
          'Mobile release validation and accessibility workspace',
        ),
      );
      expectUnclipped(tester, 'Workspace and conversation permission settings');
      expect(find.text(l10n.viewAiSuggestionHint), findsNothing);
      await tester.ensureVisible(find.text(mixed));
      await tester.tap(find.text(mixed));
      await tester.pump();
      expect(picked?.prompt, mixed);
    },
  );

  testWidgets(
    'a long recent chat title wraps without showing a subtitle',
    (tester) async {
      final l10n = lookupL10n(AppLocale.en);
      const long =
          'Troubleshooting the signed Android package, Python dependency lockfiles, and 中文 release diagnostics';
      final items = [
        SessionSummary.fromJson({
          'sessionId': 'release',
          'updatedAt': 2,
          'projections': {
            'values': {'title': long},
          },
        }),
        SessionSummary.fromJson({
          'sessionId': 'other',
          'updatedAt': 1,
          'projections': {
            'values': {'title': 'Another chat'},
          },
        }),
      ];
      AppLocale.use(AppLocale.en);
      addTearDown(() => AppLocale.use(AppLocale.zhCN));
      ChatSuggestion? picked;
      await pumpEnglish(
        tester,
        items: recentHistorySuggestions(items),
        onSuggestion: (item) => picked = item,
        width: 400,
        scale: 1,
      );
      expect(tester.takeException(), isNull);
      expectUnclipped(tester, long);
      expectUnclipped(tester, 'Another chat');
      final cards = find.byType(SuggestionCard);
      expect(
        tester.getTopLeft(cards.at(1)).dx,
        tester.getTopLeft(cards.first).dx,
      );
      expect(
        tester.getTopLeft(cards.at(1)).dy,
        greaterThan(tester.getTopLeft(cards.first).dy),
      );
      expect(find.text(l10n.viewRecentChatHint), findsNothing);
      await tester.ensureVisible(find.text(long));
      await tester.tap(find.text(long));
      await tester.pump();
      expect(picked?.sessionId, 'release');
    },
  );
}
