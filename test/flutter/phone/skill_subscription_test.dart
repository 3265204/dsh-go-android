import 'dart:async';

import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/phone/phone_skills_state.dart';
import 'package:dsh_app/state/phone/phone_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Skills extends PhoneChannel {
  final events = StreamController<PhoneSkillEvent>.broadcast(sync: true);
  final first = Completer<PhoneSkillListing>();
  int reads = 0;

  @override
  Stream<PhoneSkillEvent> get skillEvents => events.stream;

  @override
  Future<PhoneSkillListing> listSkills() async => ++reads == 1 ? first.future : listing(true);
}

PhoneSkillListing listing(bool learn) =>
    PhoneSkillListing.fromMap({'learn': learn, 'skills': [], 'drafts': [], 'legacy': [], 'archived': []});

void main() {
  late _Skills channel;
  late ProviderContainer container;
  setUp(() {
    channel = _Skills();
    container = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [
        phoneChannelProvider.overrideWithValue(channel),
        localRuntimeProvider.overrideWithBuild((ref, _) => const LocalRuntimeState()),
      ],
    );
    addTearDown(channel.events.close);
  });

  test('events during first Android listing trigger a fresh snapshot', () async {
    final initial = container.read(phoneSkillsProvider.future);
    expect(channel.events.hasListener, isTrue);
    final outcome = container.read(phoneSkillsProvider.notifier).outcomes.first;
    channel.events.add(
      PhoneSkillOutcomeEvent.fromMap({
        'name': 'test',
        'display': 'Test',
        'state': 'active',
        'change': 'promoted',
        'from': {'sessionId': 'local', 'taskId': 1},
      }),
    );
    channel.first.complete(listing(false));
    expect((await outcome).from.sessionId, 'local');
    expect((await initial).learn, isTrue);
    expect(channel.reads, 2);
  });

  test('failed initial listing releases its event subscription before retry', () async {
    final initial = container.read(phoneSkillsProvider.future);
    expect(channel.events.hasListener, isTrue);
    channel.first.completeError(const PhoneSkillException('unavailable', ''));
    await expectLater(initial, throwsA(isA<PhoneSkillException>()));
    expect(channel.events.hasListener, isFalse);
  });
}
