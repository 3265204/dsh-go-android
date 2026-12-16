import 'dart:async';

import 'package:dsh_app/phone/phone_channel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _methods = MethodChannel('dsh/test/accessibility_status');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final channel = PhoneChannel(methods: _methods);

  tearDown(() => messenger.setMockMethodCallHandler(_methods, null));

  test('own accessibility status returns while the full phone status is in flight', () async {
    final fullStatus = Completer<Object?>();
    messenger.setMockMethodCallHandler(_methods, (call) {
      if (call.method == 'status') return fullStatus.future;
      expect(call.method, 'accessibilityStatus');
      expect(call.arguments, isNull);
      return Future.value({'enabled': true, 'serviceConnected': false});
    });
    final pending = channel.status();
    final permission = await channel.readAccessibilityStatus();
    expect(fullStatus.isCompleted, isFalse);
    expect(permission?.enabled, isTrue);
    expect(permission?.serviceConnected, isFalse);
    fullStatus.complete(null);
    await pending;
  });

  test('distinguishes a switched-off service from an unreadable or older host', () async {
    expect(await channel.readAccessibilityStatus(), isNull);
    messenger.setMockMethodCallHandler(_methods, (_) async => {'enabled': null, 'serviceConnected': false});
    expect(await channel.readAccessibilityStatus(), isNull);
    messenger.setMockMethodCallHandler(_methods, (_) async => false);
    expect(await channel.readAccessibilityStatus(), isNull);
    messenger.setMockMethodCallHandler(_methods, (_) async => throw PlatformException(code: 'unavailable'));
    expect(await channel.readAccessibilityStatus(), isNull);
    messenger.setMockMethodCallHandler(_methods, (_) async => {'enabled': false, 'serviceConnected': false});
    final permission = await channel.readAccessibilityStatus();
    expect(permission?.enabled, isFalse);
    expect(permission?.serviceConnected, isFalse);
  });
}
