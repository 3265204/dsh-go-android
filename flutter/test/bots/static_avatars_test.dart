import 'dart:convert';

import 'package:dsh_app/state/plugins/bots_state.dart';
import 'package:dsh_app/ui/agents/agent_widgets.dart';
import 'package:dsh_app/ui/bots/bot_avatar.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('missing photos and agent names use static monograms', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Column(
            children: [
              BotAvatar(
                bot: DsBot(id: 'bot', name: 'Ada'),
              ),
              AgentAvatar(''),
              AgentAvatar('+3'),
            ],
          ),
        ),
      ),
    );
    expect(find.text('A'), findsOneWidget);
    expect(find.text('?'), findsOneWidget);
    expect(find.text('+3'), findsOneWidget);
  });

  testWidgets('configured bot photo still takes precedence', (tester) async {
    final pixel = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMB'
      '/6Wj3XcAAAAASUVORK5CYII=',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dsBotPhotoProvider.overrideWith((ref, key) async => pixel)],
        child: const MaterialApp(
          home: BotAvatar(
            bot: DsBot(id: 'bot', name: 'Ada', imageRef: 'photo'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('A'), findsNothing);
  });
}
