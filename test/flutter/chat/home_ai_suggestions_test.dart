import 'dart:convert';

import 'package:dsh_app/state/chat/home_ai_suggestions.dart';
import 'package:dsh_app/state/plugins/models_state.dart';
import 'package:dsh_app/state/session/read_list_identity.dart';
import 'package:dsh_app/state/session/sessions_state.dart';
import 'package:dsh_app/state/settings/ai_personalization_prefs.dart';
import 'package:dsh_app/ui/chat/empty_suggestions.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Prefs extends AiPersonalizationPrefsController {
  _Prefs(this.enabled);
  final bool enabled;

  @override
  AiPersonalizationPrefs build() => (
    homeAiSuggestionsEnabled: enabled,
    contextOptimizationEnabled: false,
    crossChatMemoryEnabled: false,
    allowSensitiveMemoryForCloud: false,
    loaded: true,
  );
}

class _Pending extends PendingModelController {
  @override
  ModelSelection? build() => null;
}

class _NewChat extends CurrentSessionController {
  @override
  String? build() => null;
}

SessionSummary _row(
  String id,
  String title,
  int order, {
  bool blank = false,
  String? origin,
}) => SessionSummary.fromJson({
  'sessionId': id,
  'updatedAt': order,
  'blank': blank,
  if (origin != null) 'origin': origin,
  'projections': {
    'values': {'title': title},
  },
  'cwd': '/private/workspace',
  'hiddenChatBody': 'Do not share this body.',
});

const _subscription = ModelCatalog(
  defaultSelection: ModelSelection(provider: 'openai-siwc', model: 'reasoning'),
  routableProviders: ['openai-siwc'],
  groups: [
    ProviderGroup('openai-siwc', 'ChatGPT', [
      ModelInfo(provider: 'openai-siwc', id: 'reasoning', name: 'Reasoning'),
    ]),
  ],
  failures: [],
);

void main() {
  test(
    'only visible, nonempty recent titles enter the prompt, with hard bounds',
    () {
      final hints = homeAiTitleHints(
        [
          _row('blank', 'Draft', 40, blank: true),
          _row('nested', 'Subagent', 39, origin: 'subagent'),
          _row('archived', 'Hidden', 38),
          _row('key', 'api_key=verified-secret', 37),
          _row('link', 'Review https://portal.example.com/request', 37),
          _row('email', 'Send to test@example.com', 37),
          _row('side', 'Side chat', 37, origin: 'side'),
          _row('rewind', 'Rewind', 37, origin: 'rewind'),
          _row('most_recent', '  Flutter\nlayouts  ', 36),
          _row('duplicate', 'Flutter layouts', 35),
          _row('long', '😀' * 100, 34),
          for (var i = 0; i < 6; i++) _row('row_$i', 'topic $i', 33 - i),
        ],
        {'archived'},
      );
      expect(hints, [
        'Flutter layouts',
        '😀' * 96,
        'topic 0',
        'topic 1',
        'topic 2',
        'topic 3',
      ]);
    },
  );

  test(
    'empty, malformed and tool-shaped results never become draft suggestions',
    () {
      expect(parseHomeAiSuggestions('not JSON'), isEmpty);
      expect(
        parseHomeAiSuggestions('{"tools":[{"name":"purchase"}]}'),
        isEmpty,
      );
      expect(
        parseHomeAiSuggestions('[{"title":"Command","prompt":"/send"}]'),
        isEmpty,
      );
      expect(
        parseHomeAiSuggestions(
          jsonEncode([
            {
              'title': 'Check constraints',
              'prompt': 'Write a checklist for testing the responsive layout.',
            },
            {'title': 'Check constraints', 'prompt': 'Duplicate.'},
          ]),
        ),
        [
          (
            title: 'Check constraints',
            prompt: 'Write a checklist for testing the responsive layout.',
          ),
        ],
      );
    },
  );

  test(
    'a concrete next action is a draft card; recent chats still open normally',
    () {
      final cards = startPageSuggestions(
        recent: [_row('chat', 'Flutter layouts', 1)],
        generated: [
          (
            title: 'Test breakpoints',
            prompt: 'Draft layout tests for 320, 600 and 840 dp widths.',
          ),
        ],
        aiHint: 'AI suggestion',
      );
      expect(cards.first.sessionId, isNull);
      expect(
        cards.first.prompt,
        'Draft layout tests for 320, 600 and 840 dp widths.',
      );
      expect(cards.last.sessionId, 'chat');
    },
  );

  test('subscription-only routes fall back to recent chat without acquiring a direct model', () async {
    final c = ProviderContainer(
      overrides: [
        aiPersonalizationPrefsProvider.overrideWith(() => _Prefs(true)),
        currentSessionProvider.overrideWith(_NewChat.new),
        pendingModelProvider.overrideWith(_Pending.new),
        currentModelCatalogProvider.overrideWithValue(_subscription),
        readListLiveConnectionProvider.overrideWith(
          (_) => fail('Subscription must never open the direct route'),
        ),
      ],
    );
    addTearDown(c.dispose);
    final provider = homeAiSuggestionsProvider('en');
    final sub = c.listen(provider, (_, _) {});
    addTearDown(sub.close);
    final suggestions = await c.read(provider.future);
    expect(suggestions, isEmpty);
    final fallback = startPageSuggestions(
      recent: [_row('chat', 'Flutter layouts', 1)],
      generated: suggestions,
      aiHint: 'AI suggestion',
    );
    expect(fallback.single.sessionId, 'chat');
  });

  test(
    'default-off short circuits before reading model settings or a chat',
    () async {
      final c = ProviderContainer(
        overrides: [
          aiPersonalizationPrefsProvider.overrideWith(() => _Prefs(false)),
          currentModelCatalogProvider.overrideWith(
            (_) => fail('Disabled suggestions must not read the model catalog'),
          ),
          currentSessionProvider.overrideWith(
            () =>
                throw StateError('Disabled suggestions must not inspect chats'),
          ),
        ],
      );
      addTearDown(c.dispose);
      final provider = homeAiSuggestionsProvider('zh');
      final sub = c.listen(provider, (_, _) {});
      addTearDown(sub.close);
      expect(await c.read(provider.future), isEmpty);
    },
  );
}
