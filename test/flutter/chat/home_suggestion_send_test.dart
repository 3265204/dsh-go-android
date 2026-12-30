import 'dart:async';
import 'dart:typed_data';

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/account/balance_state.dart';
import 'package:dsh_app/state/chat/attachments.dart';
import 'package:dsh_app/state/chat/composer_quote.dart';
import 'package:dsh_app/state/chat/draft_store.dart';
import 'package:dsh_app/state/chat/home_ai_suggestions.dart';
import 'package:dsh_app/state/content/media_generation.dart';
import 'package:dsh_app/state/engine/connection_state.dart';
import 'package:dsh_app/state/session/read_list_identity.dart';
import 'package:dsh_app/state/session/session_detail_state.dart';
import 'package:dsh_app/state/session/sessions_state.dart';
import 'package:dsh_app/state/settings/settings_state.dart';
import 'package:dsh_app/ui/chat/chat_screen.dart';
import 'package:dsh_app/ui/theme/app_theme.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _question = 'How can I verify the next release?';
const _other = 'Summarize the changelog.';

class _Host extends DshCarrier {
  int creates = 0;
  Completer<void>? creating;
  bool reject = false;
  final prompts = <Map<String, Object?>>[];

  @override
  String get kind => 'test';
  @override
  DshTracer? get tracer => null;
  @override
  Future<void> close() async {}
  @override
  Future<DshMuxLink> openLink(MuxOptions options) async => throw const DshCarrierRefusedException('test', 'offline');

  @override
  Future<RpcResult> call(String endpoint, Map<String, Object?> args, {Duration? timeout}) async {
    if (endpoint == 'session/create') {
      creates++;
      await creating?.future;
      return const RpcOk({'sessionId': 'new-session'});
    }
    if (endpoint == 'session/prompt') {
      prompts.add(args['request']! as Map<String, Object?>);
      if (reject) return const RpcError(DshRemoteException('rejected', 'Message rejected'));
    }
    return const RpcOk(null);
  }
}

class _Client extends DshClient {
  _Client(super.carrier) : super.withCarrier();

  @override
  Stream<DshEvent> watch(String sessionId, {WatchOptions options = const WatchOptions()}) =>
      Stream.multi((stream) => stream.add(SessionSnapshotEvent.fromJson(sessionId, const {})));
}

void main() {
  late _Host host;
  late ProviderContainer container;

  Future<void> pumpHome(WidgetTester tester, {bool withDraft = false}) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dsh/phone/events'),
      (_) async => null,
    );
    host = _Host();
    final client = _Client(host);
    addTearDown(client.close);
    container = ProviderContainer.test(
      overrides: [
        activeConnectionProvider.overrideWithValue(AsyncData(HostConnection(client: client, isLocal: true))),
        readListLiveConnectionProvider.overrideWithValue(null),
        localRuntimeProvider.overrideWithBuild((_, _) => const LocalRuntimeState()),
        balanceProvider.overrideWithBuild((_, _) => const BalanceState()),
        sessionPanelsProvider('new-session').overrideWithBuild((_, _) => SessionPanels.empty),
        homeAiSuggestionsProvider('en').overrideWithValue(
          const AsyncData([(title: 'Check release', prompt: _question), (title: 'Summarize', prompt: _other)]),
        ),
      ],
    );
    await tester.runAsync(() => container.read(settingsProvider.notifier).ready);
    if (withDraft) {
      final store = container.read(draftStoreProvider.notifier);
      store.save('another-chat', 'Keep this', const []);
      store.save('new', 'Unfinished message', [DraftAttachment(name: 'draft.txt', bytes: Uint8List(1))]);
      container.read(composerQuoteProvider.notifier).set('new', 'Quoted passage');
      container.read(generateModeProvider.notifier).set('new', const GenerateParams());
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildLightTheme(),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          locale: AppLocale.en,
          home: const ChatScreen(backdrop: false),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(_question), findsOneWidget);
  }

  testWidgets('one tap creates a conversation and sends the displayed question once', (tester) async {
    await pumpHome(tester);
    expect(host.creates, 0);
    expect(host.prompts, isEmpty);
    expect(
      tester.getSemantics(find.text(_question)).getSemanticsData().hint,
      'AI suggestion. Tap to send in a new chat.',
    );
    await tester.tap(find.text(_question));
    await tester.pump();
    expect(host.creates, 1);
    expect(container.read(currentSessionProvider), 'new-session');
    expect(host.prompts.single['sessionId'], 'new-session');
    expect(host.prompts.single['content'], [
      {'type': 'text', 'text': _question},
    ]);
    expect(container.read(draftStoreProvider).drafts, isEmpty);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('creation skips the composer and ignores a second tap', (tester) async {
    await pumpHome(tester, withDraft: true);
    host.creating = Completer<void>();
    final editor = tester.widget<EditableText>(find.byType(EditableText)).controller;
    final edits = <String>[];
    editor.addListener(() => edits.add(editor.text));
    await tester.tap(find.text(_question));
    await tester.tap(find.text(_other));
    await tester.pump();
    expect(host.creates, 1);
    expect(host.prompts, isEmpty);
    expect(editor.text, isEmpty);
    expect(container.read(draftStoreProvider).drafts['new'], isNull);
    host.creating!.complete();
    await tester.pump();
    expect(edits, isNot(contains(_question)));
    expect(host.prompts.single['content'], [
      {'type': 'text', 'text': _question},
    ]);
  });

  testWidgets('switching chats during creation cancels the pending send', (tester) async {
    await pumpHome(tester, withDraft: true);
    host.creating = Completer<void>();
    await tester.tap(find.text(_question));
    await tester.pump();
    expect(host.creates, 1);
    container.read(currentSessionProvider.notifier).select('another-chat');
    host.creating!.complete();
    await tester.pump();
    expect(host.prompts, isEmpty);
    expect(container.read(currentSessionProvider), 'another-chat');
    expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, 'Keep this');
  });

  testWidgets('a rejected suggestion returns to the composer for retry', (tester) async {
    await pumpHome(tester);
    host.reject = true;
    await tester.tap(find.text(_question));
    await tester.pump();
    expect(host.prompts, hasLength(1));
    expect(container.read(draftStoreProvider).drafts['new-session']?.text, _question);
    expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, _question);
  });

  testWidgets('tapping a suggestion discards only the start-page draft and sends the card alone', (tester) async {
    await pumpHome(tester, withDraft: true);
    expect(find.text('Unfinished message'), findsOneWidget);
    expect(find.text('draft.txt'), findsOneWidget);
    await tester.tap(find.text(_question));
    await tester.pump();
    expect(host.creates, 1);
    expect(container.read(currentSessionProvider), 'new-session');
    expect(host.prompts.single['content'], [
      {'type': 'text', 'text': _question},
    ]);
    final drafts = container.read(draftStoreProvider).drafts;
    expect(drafts.keys, ['another-chat']);
    expect(drafts['another-chat']?.text, 'Keep this');
    expect(container.read(composerQuoteProvider), isEmpty);
    expect(container.read(generateModeProvider).byKey, isEmpty);

    container.read(currentSessionProvider.notifier).select(null);
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, isEmpty);
    expect(find.text('draft.txt'), findsNothing);
  });
}
