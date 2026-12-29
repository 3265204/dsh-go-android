import 'package:dsh_app/state/phone/phone_state.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const methods = MethodChannel('test/phone-policy-readback');

  for (final key in ['localOcrEnabled', 'autoDismissEnabled']) {
    late ProviderContainer container;
    late List<MethodCall> calls;
    late bool accepted;
    bool? reported;

    setUp(() {
      calls = [];
      accepted = true;
      reported = true;
      container = ProviderContainer.test(
        overrides: [
          phoneChannelProvider.overrideWithValue(PhoneChannel(methods: methods)),
          phoneProvider.overrideWithBuild(
            (ref, notifier) => const PhoneState(
              loaded: true,
              policies: PhonePolicies(localOcrEnabled: false, autoDismissEnabled: false),
            ),
          ),
        ],
      );
    });

    Future<bool> enable(WidgetTester tester) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(methods, (call) async {
        calls.add(call);
        if (call.method == 'setPolicies') return accepted;
        if (call.method == 'getPolicies') return reported == null ? null : {key: reported};
        throw StateError('Unexpected call ${call.method}');
      });
      final controller = container.read(phoneProvider.notifier);
      return key == 'localOcrEnabled' ? controller.setLocalOcrEnabled(true) : controller.setAutoDismissEnabled(true);
    }

    bool? current() {
      final policies = container.read(phoneProvider).policies!;
      return key == 'localOcrEnabled' ? policies.localOcrEnabled : policies.autoDismissEnabled;
    }

    testWidgets('$key reports success only after matching readback', (tester) async {
      expect(await enable(tester), isTrue);
      expect(calls.map((call) => call.method), ['setPolicies', 'getPolicies']);
      expect(calls.first.arguments, {key: true});
      expect(current(), isTrue);
    });

    testWidgets('$key does not report a write that did not stick', (tester) async {
      reported = false;
      expect(await enable(tester), isFalse);
      expect(current(), isFalse);
    });

    testWidgets('$key stays unknown when the native readback is unavailable', (tester) async {
      reported = null;
      expect(await enable(tester), isFalse);
      expect(current(), isNull);
    });

    testWidgets('$key still reports a rejected write when the value happens to match', (tester) async {
      accepted = false;
      expect(await enable(tester), isFalse);
      expect(current(), isTrue);
    });
  }
}
