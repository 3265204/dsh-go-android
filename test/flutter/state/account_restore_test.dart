import 'dart:async';

import 'package:dsh_app/state/account/account_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _LocalAccount extends Fake implements AccountApi {
  final snapshots = StreamController<AccountView>.broadcast(sync: true);

  @override
  Stream<AccountView> watch() => snapshots.stream;

  @override
  Future<AccountProfile> getProfile() async => const AccountProfile(id: 'local-test');

  void publish(String status) {
    snapshots.add(
      AccountView.fromJson({
        'type': 'snapshot',
        'state': {'status': status},
      }),
    );
  }
}

void main() {
  test('the local engine restores the account after restart and can report a later sign-out', () async {
    final first = _LocalAccount();
    final restarted = _LocalAccount();
    addTearDown(first.snapshots.close);
    addTearDown(restarted.snapshots.close);
    final scope = ProviderContainer.test(overrides: [accountApiProvider.overrideWithValue(first)]);
    expect(scope.read(accountProvider).signedIn, isFalse);
    first.publish('credential-stored');
    await scope.pump();
    expect(scope.read(accountProvider).profile?.id, 'local-test');

    scope.updateOverrides([accountApiProvider.overrideWithValue(null)]);
    await scope.pump();
    expect(scope.read(accountProvider).connected, isFalse);
    expect(scope.read(accountProvider).signedIn, isTrue);
    // Offline lists retain the previous identity until a new host attaches.
    expect(scope.read(accountProvider.notifier).readListIdentityKnown, isTrue);

    scope.updateOverrides([accountApiProvider.overrideWithValue(restarted)]);
    await scope.pump();
    expect(scope.read(accountProvider.notifier).readListIdentityKnown, isFalse);
    restarted.publish('credential-stored');
    await scope.pump();
    expect(scope.read(accountProvider).signedIn, isTrue);
    expect(scope.read(accountProvider.notifier).readListIdentityKnown, isTrue);
    restarted.publish('signed-out');
    expect(scope.read(accountProvider).signedIn, isFalse);
    expect(scope.read(accountProvider).profile, isNull);
  });
}
