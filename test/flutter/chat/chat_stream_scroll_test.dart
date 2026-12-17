import 'package:dsh_app/state/chat/chat_state.dart';
import 'package:dsh_app/state/engine/connection_state.dart';
import 'package:dsh_app/ui/chat/chat_list.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Chat extends ChatController {
  _Chat() : super('stream');

  final history = List<ChatItem>.generate(
    400,
    (i) => UserChatItem(seq: i + 1, time: DateTime(2026), text: 'Past message $i', images: const [], files: const []),
  );

  ChatState draft(int tick) => ChatState(
    loading: false,
    running: true,
    items: [
      ...history,
      AssistantChatItem(id: 'd1', text: 'Repeated draft $tick', reasoning: '', streaming: true),
    ],
  );

  @override
  ChatState build() => draft(0);
  void stream(int tick) => state = draft(tick);
  void append() => state = ChatState(
    loading: false,
    items: [
      ...history,
      const AssistantChatItem(id: 'd1', seq: 401, text: 'Final', reasoning: ''),
      const AssistantChatItem(id: 'new', seq: 402, text: 'New message', reasoning: ''),
    ],
  );
}

void main() {
  testWidgets('scrolling through history while a reply streams counts only newly appended rows', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final chat = _Chat();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activeConnectionProvider.overrideWithValue(const AsyncData(null)),
          chatProvider('stream').overrideWith(() => chat),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const Scaffold(body: ChatList(sessionId: 'stream', topInset: 10, bottomInset: 24)),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    final list = find.byType(CustomScrollView);
    await tester.drag(list, const Offset(0, 480));
    await tester.pump(const Duration(milliseconds: 500));
    final position = tester.widget<CustomScrollView>(list).controller!.position;
    expect(position.extentAfter, greaterThan(160));
    final reading = position.pixels;
    for (var i = 1; i <= 10; i++) {
      chat.stream(i);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(milliseconds: 500));
    final jump = find.byKey(const ValueKey('jump'));
    expect(jump, findsOneWidget);
    expect(position.pixels, reading);
    expect(find.descendant(of: jump, matching: find.text('1')), findsNothing);
    chat.append();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.descendant(of: jump, matching: find.text('1')), findsOneWidget);
    await tester.tap(jump);
    await tester.pumpAndSettle();
    expect(position.extentAfter, closeTo(0, 1));
  });
}
