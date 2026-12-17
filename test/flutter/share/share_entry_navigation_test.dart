import 'package:dsh_app/ui/share/share_entry.dart';
import 'package:dsh_app/ui/share/share_navigation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('whole-conversation sharing forwards the exact session and scope', (tester) async {
    ShareSubject? seen;
    ShareScope? seenScope;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharePanelOpenerProvider.overrideWithValue((context, subject, {scope}) async {
            seen = subject;
            seenScope = scope;
          }),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) =>
                  TextButton(onPressed: () => shareConversation(context, 'chat-42'), child: const Text('Share')),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Share'));
    expect((seen as ConversationSubject).sessionId, 'chat-42');
    expect(seenScope, ShareScope.whole);
  });
}
