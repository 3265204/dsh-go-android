import 'dart:async';

import 'package:dsh_app/notify/notify_channel.dart';
import 'package:dsh_app/state/phone/access_state.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const methods = MethodChannel('dsh/notify');
  final notify = NotifyChannel();
  tearDown(() => messenger.setMockMethodCallHandler(methods, null));

  test('reading notification access never opens a prompt and dismissal does not grant access', () async {
    final calls = <String>[];
    final answer = Completer<bool>();
    messenger.setMockMethodCallHandler(methods, (call) async {
      calls.add(call.method);
      if (call.method == 'openSettings') return answer.future;
      return {'enabled': false};
    });
    expect((await notify.status()).enabled, isFalse);
    expect(calls, ['status']);
    bool? opened;
    final pending = notify.openSettings().then((value) => opened = value);
    await Future<void>.delayed(Duration.zero);
    expect(opened, isNull);
    answer.complete(true);
    await pending;
    expect(opened, isTrue);
    expect(AccessItem.notifications.opensDialog, isTrue);
    expect((await notify.status()).enabled, isFalse);
    expect(calls, ['status', 'openSettings', 'status']);
  });

  test('a failed or missing permission reading stays unknown', () async {
    messenger.setMockMethodCallHandler(methods, (call) async => {});
    expect((await notify.status()).native, isFalse);
    messenger.setMockMethodCallHandler(methods, (call) async => throw PlatformException(code: 'unavailable'));
    expect((await notify.status()).native, isFalse);
    expect(await notify.openSettings(), isFalse);
  });
}
