import 'package:dsh_app/notify/chat_alerts.dart';
import 'package:dsh_app/notify/notify_channel.dart';
import 'package:dsh_app/state/account/notify_state.dart' show appForegroundProvider, notifyChannelProvider;
import 'package:dsh_app/state/engine/connection_state.dart';
import 'package:dsh_app/state/engine/hosts_state.dart';
import 'package:dsh_app/state/phone/phone_state.dart';
import 'package:dsh_app/state/phone/phone_turn_end.dart';
import 'package:dsh_app/state/plugins/bots_state.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Phone extends PhoneChannel {
  _Phone(this.initial);
  final PhoneStatus initial;

  @override
  Future<PhoneStatus> status() async => initial;

  @override
  Stream<PhoneStatus> get statusChanges => const Stream.empty();
}

class _Notices extends NotifyChannel {
  final keys = <String>[];

  @override
  Future<bool> tryShow(NotifyPost post, {bool Function()? stillCurrent}) async {
    keys.add(post.key);
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const methods = MethodChannel('dsh/phone');
  late _Notices notices;
  late List<int> finishes;
  var busy = false;

  setUp(() {
    notices = _Notices();
    finishes = [];
    busy = false;
    messenger.setMockMethodCallHandler(methods, (call) async {
      expect(call.method, 'finishTask');
      final args = call.arguments as Map;
      expect(args['reopen'], isTrue);
      finishes.add(args['taskId'] as int);
      return {'closed': !busy, 'busy': busy, if (args['sessionId'] == 'assistant') 'assistant': true};
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(methods, null));

  Future<PhoneTurnEndController> start(PhoneStatus initial) async {
    final container = ProviderContainer.test(
      overrides: [
        phoneChannelProvider.overrideWithValue(_Phone(initial)),
        notifyChannelProvider.overrideWithValue(notices),
        localConnectionProvider.overrideWithBuild((_, _) => null),
        phoneReturnPrefProvider.overrideWithBuild((_, _) => true),
        appForegroundProvider.overrideWithBuild((_, _) => false),
        dsBotSessionFilterProvider.overrideWithValue((_, _) => false),
      ],
    );
    final controller = container.read(phoneTurnEndProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    return controller;
  }

  test('native receipts close both tasks and only the ordinary task posts a phone alert', () async {
    await start(
      const PhoneStatus(
        taskProtocol: 1,
        tasks: [
          PhoneTaskStatus(id: 1, sessionId: 'assistant', endedRunId: 'a', endedGeneration: 1),
          PhoneTaskStatus(id: 2, sessionId: 'ordinary', endedRunId: 'b', endedGeneration: 1),
        ],
      ),
    );
    expect(finishes, [1, 2]);
    expect(notices.keys, ['phone-2']);
  });

  const legacy = PhoneStatus(task: PhoneTaskStatus(id: 3, active: true));
  ChatAlert turn(String session) => ChatAlert(
    host: HostRef.local,
    sessionId: session,
    key: turnKey,
    kind: AlertKind.done,
    turnEndKind: 'completed',
    title: '',
    text: '',
  );

  test('legacy assistant retry leaves the regular chat alert eligible', () async {
    final controller = await start(legacy);
    controller.link.began(['assistant']);
    busy = true;
    final pending = await controller.onTurnEnd(turn('assistant'))!;
    expect(pending.busy, isTrue);
    expect(controller.link.armed, isTrue);
    busy = false;
    final result = await controller.onTurnEnd(turn('assistant'))!;
    expect(finishes, [3, 3]);
    expect(result.assistant, isTrue);
    expect(result.closed, isTrue);
    expect(result.current, isTrue);
    expect(result.notified, isFalse);
    expect(notices.keys, isEmpty);
  });

  test('legacy replies without an assistant flag retain the phone notification fallback', () async {
    final controller = await start(legacy);
    controller.link.began(['ordinary']);
    final result = await controller.onTurnEnd(turn('ordinary'))!;
    expect(result.assistant, isFalse);
    expect(result.notified, isTrue);
    expect(notices.keys, ['phone-3']);
  });
}
