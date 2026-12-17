import 'package:dsh_client/dsh_client.dart';

import '../../l10n/l10n.dart';
import '../../state/chat/home_ai_suggestions.dart' show HomeAiSuggestion;
import '../theme/app_icons.dart';
import './empty_actions.dart' show SuggestionTint;
import './empty_state.dart' show ChatSuggestion;

/// 从最近的非空会话生成首页建议，点击回到原会话。
List<ChatSuggestion> recentHistorySuggestions(Iterable<SessionSummary> sessions, {int limit = 4}) {
  final sorted = [...sessions]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  final seenTitles = <String>{};
  final suggestions = <ChatSuggestion>[];
  for (final session in sorted) {
    if (session.isSubagent || session.blank) continue;
    final title = session.title?.trim() ?? '';
    if (title.isEmpty || !seenTitles.add(title)) continue;
    final index = suggestions.length;
    suggestions.add(
      ChatSuggestion(
        index.isEven ? AppIcons.conversations : AppIcons.history,
        title,
        '',
        onTapHint: appL10n.viewRecentChatHint,
        tint: SuggestionTint.values[index % SuggestionTint.values.length],
        sessionId: session.sessionId,
      ),
    );
    if (suggestions.length >= limit) break;
  }
  return suggestions;
}

/// A generated card only prepares an editable request; existing chats remain
/// reachable whether generation succeeds, is unavailable or has not finished.
List<ChatSuggestion> startPageSuggestions({
  required Iterable<SessionSummary> recent,
  required List<HomeAiSuggestion> generated,
  required String aiHint,
}) {
  final ai = generated.take(3).toList();
  return [
    for (final (i, item) in ai.indexed)
      ChatSuggestion(
        AppIcons.tip,
        item.title,
        item.prompt,
        onTapHint: aiHint,
        showDraftPreview: true,
        tint: SuggestionTint.values[i % SuggestionTint.values.length],
      ),
    ...recentHistorySuggestions(recent, limit: 4 - ai.length),
  ];
}
