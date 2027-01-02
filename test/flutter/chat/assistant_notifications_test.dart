import 'dart:async';

import 'package:dsh_app/state/account/notify_state.dart';
import 'package:dsh_app/state/engine/connection_state.dart';
import 'package:dsh_app/state/engine/hosts_state.dart';
import 'package:dsh_app/state/phone/phone_state.dart';
import 'package:dsh_app/state/plugins/bots_state.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../client/protocol_host.dart';

class _Source implements AlertSource {
  final incoming = StreamController<HostEvent>.broadcast(sync: true);
  @override
  Stream<HostEvent> get events => incoming.stream;
  @override
  bool get connected => true;
  @override
  List<HostEvent> get pendingRequests => const [];
  @override
  Future<List<SessionSummary>> listSessions() async => const [];
  @override
  Future<ToolCallPart?> approvalCall(ApprovalRequest request) async => null;
  @override
  Future<TurnOutcome?> lastTurn(String sessionId) async =>
      const TurnOutcome(seq: 10, reason: TurnEndReason('completed'));
}

class _Phone extends PhoneChannel {
  @override
  Future<PhoneStatus> status() async => const PhoneStatus(enabled: false);
  @override
  Stream<PhoneStatus> get statusChanges => const Stream.empty();
}

class _Notifications extends NotifyChannel {
  final posts = <NotifyPost>[];
  final withdrawn = <String>[];
  @override
  Future<NotifySystemStatus> status() async => const NotifySystemStatus();
  @override
  Stream<NotifyAction> get actions => const Stream.empty();
  @override
  Future<void> show(NotifyPost post) async => posts.add(post);
  @override
  Future<void> cancel(String group, String key) async => withdrawn.add(key);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('headless alerts and the later app shell share approvals, questions and turn outcomes', () async {
    const session = 'assistant-session';
    final source = _Source();
    final notices = _Notifications();
    final client = DshClient.withCarrier(ProtocolHost('0.4.0-rc.2'));
    addTearDown(client.close);
    addTearDown(source.incoming.close);
    await client.mux.ready(timeout: const Duration(seconds: 1));
    var trackers = 0;
    final scope = ProviderContainer.test(
      overrides: [
        localConnectionProvider.overrideWithBuild((_, _) => HostConnection(client: client, isLocal: true)),
        appForegroundProvider.overrideWithBuild((_, _) => false),
        phoneChannelProvider.overrideWithValue(_Phone()),
        notifyChannelProvider.overrideWithValue(notices),
        dsBotSessionFilterProvider.overrideWithValue((_, _) => false),
        notifyPrefsProvider.overrideWithBuild((_, _) => const NotifyPrefs(loaded: true)),
        alertTimingProvider.overrideWithValue((announce: Duration.zero, reconcile: Duration.zero)),
        alertSourceFactoryProvider.overrideWithValue((_) {
          trackers++;
          return source;
        }),
      ],
    );
    scope.listen(chatAlertsProvider, (_, _) {});
    await pumpEventQueue();
    const approval = ApprovalRequestedEvent(
      ApprovalRequest(eventId: 'a', sessionId: session, toolName: 'write', reason: 'review'),
    );
    const question = UserQuestionRequestedEvent(
      UserQuestionRequest(
        eventId: 'q',
        sessionId: session,
        questions: [UserQuestion(id: 'one', question: 'Which?')],
      ),
    );
    source.incoming.add(approval);
    await pumpEventQueue();
    expect(notices.posts.single.kind, 'approval');

    // ChatAlertHost attaches to the same container when the main activity opens.
    scope.listen(chatAlertsProvider, (_, _) {});
    source.incoming
      ..add(approval)
      ..add(const HostRequestCancelledEvent('a'))
      ..add(question)
      ..add(question);
    await pumpEventQueue();
    source.incoming.add(const HostRequestCancelledEvent('q'));
    for (var i = 0; i < 2; i++) {
      source.incoming
        ..add(const SessionStatusEvent(session, true))
        ..add(const SessionStatusEvent(session, false));
      await pumpEventQueue();
    }
    expect(trackers, 1);
    expect(notices.posts.map((p) => p.kind), ['approval', 'question', 'done']);
    expect(notices.posts.map((p) => p.key), ['a', 'q', turnKey]);
    expect(notices.posts.every((p) => p.group == notifyGroup(HostRef.local, session)), isTrue);
    expect(notices.withdrawn, ['a', 'q']);
  });
}
