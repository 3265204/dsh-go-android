import 'dart:async';

import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/phone/access_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _StorageBridge extends Fake implements RuntimeBridge {
  _StorageBridge(this.access);

  final StorageAccess access;
  final settings = Completer<bool>();
  var opened = false;

  @override
  Future<StorageAccess> requestStorage() async => access;

  @override
  Future<bool> openAllFilesAccess() {
    opened = true;
    return settings.future;
  }
}

void main() {
  AccessDriver driver(_StorageBridge bridge) {
    final container = ProviderContainer.test(overrides: [runtimeBridgeProvider.overrideWithValue(bridge)]);
    return container.read(accessDriverProvider);
  }

  test('all-files access opens without the obsolete write grant and waits for the settings result', () async {
    final bridge = _StorageBridge(
      StorageAccess.fromMap({'granted': false, 'permission': false, 'legacy': false, 'requiresAllFilesAccess': true}),
    );
    bool? result;
    final pending = driver(bridge).open(AccessItem.storage, again: true).then((value) => result = value);
    await Future<void>.delayed(Duration.zero);
    expect(bridge.opened, isTrue);
    expect(result, isNull);
    bridge.settings.complete(false);
    await pending;
    expect(result, isFalse);
  });

  test('an existing all-files grant never opens settings again', () async {
    final bridge = _StorageBridge(StorageAccess.fromMap({'granted': true, 'requiresAllFilesAccess': true}));
    bridge.settings.complete(false);
    expect(await driver(bridge).open(AccessItem.storage), isTrue);
    expect(bridge.opened, isFalse);
  });

  test('older hosts retain their fallback while Android 10 can explicitly exclude it', () {
    const legacyReply = {'granted': false, 'permission': true, 'legacy': false};
    expect(StorageAccess.fromMap(legacyReply).requiresAllFilesAccess, isTrue);
    expect(StorageAccess.fromMap({...legacyReply, 'requiresAllFilesAccess': false}).requiresAllFilesAccess, isFalse);
    expect(StorageAccess.fromMap({'permission': false, 'legacy': true}).requiresAllFilesAccess, isFalse);
  });
}
