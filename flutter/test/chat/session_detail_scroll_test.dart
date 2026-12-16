import 'package:dsh_app/state/chat/chat_state.dart';
import 'package:dsh_app/state/engine/connection_state.dart';
import 'package:dsh_app/ui/session/session_detail_page.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('scroll past the detail header without rebuilding settled fades', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activeConnectionProvider.overrideWithValue(const AsyncData(null)),
          chatProvider('s').overrideWithBuild((_, _) => const ChatState(title: 'Chat', loading: false)),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const SessionDetailPage(sessionId: 's'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final controller = tester.widget<NestedScrollView>(find.byType(NestedScrollView)).controller!;
    Future<void> scroll(double value) async {
      controller.jumpTo(value);
      await tester.pump();
    }

    Opacity hero() => tester.widget(
      find
          .ancestor(
            of: find.byType(SessionHero, skipOffstage: false),
            matching: find.byType(Opacity, skipOffstage: false),
          )
          .first,
    );
    final max = controller.position.maxScrollExtent;
    await scroll(max * 0.75);
    expect(hero().opacity, 0);
    final settled = hero();
    for (var i = 1; i <= 8; i++) {
      await scroll(max * (0.75 + 0.025 * i));
      expect(hero(), same(settled));
    }
    await scroll(0);
    expect(hero().opacity, 1);
  });
}
