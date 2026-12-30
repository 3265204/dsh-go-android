import 'dart:async';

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
    Object? reported;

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

    Future<bool> write(WidgetTester tester, {bool enabled = true}) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(methods, (call) async {
        calls.add(call);
        if (call.method == 'setPolicies') return accepted;
        if (call.method == 'getPolicies') return reported == null ? null : {key: reported};
        throw StateError('Unexpected call ${call.method}');
      });
      final controller = container.read(phoneProvider.notifier);
      return key == 'localOcrEnabled'
          ? controller.setLocalOcrEnabled(enabled)
          : controller.setAutoDismissEnabled(enabled);
    }

    bool? current() {
      final policies = container.read(phoneProvider).policies!;
      return key == 'localOcrEnabled' ? policies.localOcrEnabled : policies.autoDismissEnabled;
    }

    testWidgets('$key reports success only after matching readback', (tester) async {
      expect(await write(tester), isTrue);
      expect(calls.map((call) => call.method), ['setPolicies', 'getPolicies']);
      expect(calls.first.arguments, {key: true});
      expect(current(), isTrue);
    });

    testWidgets('$key does not report a write that did not stick', (tester) async {
      reported = false;
      expect(await write(tester), isFalse);
      expect(current(), isFalse);
    });

    testWidgets('$key stays unknown when the native readback is unavailable', (tester) async {
      reported = null;
      expect(await write(tester), isFalse);
      expect(current(), isNull);
    });

    testWidgets('$key still reports a rejected write when the value happens to match', (tester) async {
      accepted = false;
      expect(await write(tester), isFalse);
      expect(current(), isTrue);
    });

    testWidgets('$key disabling requires an explicit false readback', (tester) async {
      expect(await write(tester), isTrue);
      reported = false;
      expect(await write(tester, enabled: false), isTrue);
      expect(current(), isFalse);
      reported = 'false';
      expect(await write(tester, enabled: false), isFalse);
      expect(current(), isNull);
    });

    testWidgets('$key survives a late snapshot while the other switch still refreshes', (tester) async {
      final snapshot = Completer<Object?>();
      var reads = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(methods, (call) async {
        if (call.method == 'setPolicies') return true;
        if (++reads == 1) return await snapshot.future;
        return {key: true};
      });
      final controller = container.read(phoneProvider.notifier);
      final pending = controller.refreshPolicies();
      await tester.pump();
      final ocr = key == 'localOcrEnabled';
      expect(await (ocr ? controller.setLocalOcrEnabled(true) : controller.setAutoDismissEnabled(true)), isTrue);
      snapshot.complete({'localOcrEnabled': !ocr, 'autoDismissEnabled': ocr});
      await pending;
      final policies = container.read(phoneProvider).policies!;
      expect(policies.localOcrEnabled, isTrue);
      expect(policies.autoDismissEnabled, isTrue);
    });

    testWidgets('$key keeps a newer full refresh when an older readback finishes last', (tester) async {
      final first = Completer<Object?>();
      var reads = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(methods, (call) async {
        if (call.method == 'setPolicies') return true;
        return ++reads == 1 ? await first.future : {key: false};
      });
      final controller = container.read(phoneProvider.notifier);
      final old = key == 'localOcrEnabled'
          ? controller.setLocalOcrEnabled(true)
          : controller.setAutoDismissEnabled(true);
      await tester.pump();
      expect(reads, 1);
      await controller.refreshPolicies();
      first.complete({key: true});
      expect(await old, isFalse);
      expect(current(), isFalse);
    });

    testWidgets('$key applies a newer snapshot even when the write reads back first', (tester) async {
      final first = Completer<Object?>();
      final second = Completer<Object?>();
      var reads = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(methods, (call) async {
        if (call.method == 'setPolicies') return true;
        return ++reads == 1 ? await first.future : await second.future;
      });
      final controller = container.read(phoneProvider.notifier);
      final old = key == 'localOcrEnabled'
          ? controller.setLocalOcrEnabled(true)
          : controller.setAutoDismissEnabled(true);
      await tester.pump();
      final refresh = controller.refreshPolicies();
      await tester.pump();
      expect(reads, 2);
      first.complete({key: true});
      expect(await old, isTrue);
      second.complete({key: false});
      await refresh;
      expect(current(), isFalse);
    });

    testWidgets('$key ignores a late reply to a superseded write', (tester) async {
      final first = Completer<Object?>();
      var reads = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(methods, (call) async {
        if (call.method == 'setPolicies') return true;
        return ++reads == 1 ? await first.future : {key: false};
      });
      final controller = container.read(phoneProvider.notifier);
      Future<bool> change(bool enabled) =>
          key == 'localOcrEnabled' ? controller.setLocalOcrEnabled(enabled) : controller.setAutoDismissEnabled(enabled);
      final old = change(true);
      await tester.pump();
      expect(reads, 1);
      expect(current(), isFalse);
      expect(await change(false), isTrue);
      first.complete({key: true});
      expect(await old, isFalse);
      expect(current(), isFalse);
    });
  }
}
