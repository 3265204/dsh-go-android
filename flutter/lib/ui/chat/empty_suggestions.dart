import 'package:dsh_client/dsh_client.dart';

import '../../l10n/l10n.dart';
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
        detail: appL10n.viewRecentChatHint,
        tint: SuggestionTint.values[index % SuggestionTint.values.length],
        sessionId: session.sessionId,
      ),
    );
    if (suggestions.length >= limit) break;
  }
  return suggestions;
}
