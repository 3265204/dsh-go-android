import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/ui/chat/empty_suggestions.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('recent history suggestions use recent non-blank top-level conversations', () {
    final now = DateTime(2026, 12, 16, 15);
    SessionSummary session(String id, String? title, {required int minutesAgo, bool blank = false, String? origin}) =>
        SessionSummary(
          sessionId: id,
          updatedAt: now.subtract(Duration(minutes: minutesAgo)),
          running: false,
          blank: blank,
          agentAvailable: true,
          origin: origin,
          projections: SessionProjections(1, {'title': ?title}),
        );

    final suggestions = recentHistorySuggestions([
      session('older', 'Plan trip', minutesAgo: 30),
      session('newer', 'Fix build', minutesAgo: 2),
      session('blank', 'Blank draft', minutesAgo: 1, blank: true),
      session('child', 'Child task', minutesAgo: 0, origin: 'subagent'),
      session('duplicate', 'Fix build', minutesAgo: 20),
      session('untitled', null, minutesAgo: 3),
    ]);

    expect(suggestions.map((s) => s.label), ['Fix build', 'Plan trip']);
    expect(suggestions.map((s) => s.sessionId), ['newer', 'older']);
    expect(suggestions.every((s) => s.detail == appL10n.viewRecentChatHint), isTrue);
  });
}
