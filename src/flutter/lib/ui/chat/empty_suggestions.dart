import '../../state/chat/home_ai_suggestions.dart' show HomeAiSuggestion;
import '../theme/app_icons.dart';
import './empty_actions.dart' show SuggestionTint;
import './empty_state.dart' show ChatSuggestion;

/// Show the full request that tapping the card will send.
List<ChatSuggestion> startPageSuggestions({
  required List<HomeAiSuggestion> generated,
  required String aiHint,
}) {
  final ai = generated.take(3).toList();
  return [
    for (final (i, item) in ai.indexed)
      ChatSuggestion(
        AppIcons.send,
        item.title,
        item.prompt,
        onTapHint: aiHint,
        showDraftPreview: true,
        tint: SuggestionTint.values[i % SuggestionTint.values.length],
      ),
  ];
}
