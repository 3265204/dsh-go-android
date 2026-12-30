import 'dart:async';
import 'dart:convert';

import 'package:dsh_app/state/chat/draft_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const prefs = MethodChannel('plugins.flutter.io/shared_preferences');
  setUp(SharedPreferences.resetStatic);

  Future<void> hide(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  for (final throws in [false, true]) {
    testWidgets('hide retries a failed timer write without a new edit (throws=$throws)', (tester) async {
      var attempts = 0;
      String? saved;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(prefs, (call) async {
        if (call.method == 'getAll') return <String, Object>{};
        if (call.method != 'setString') throw StateError(call.method);
        if (++attempts == 1) {
          if (throws) throw PlatformException(code: 'write_failed');
          return false;
        }
        saved = call.arguments['value'] as String;
        return true;
      });
      final store = ProviderContainer.test().read(draftStoreProvider.notifier);
      await tester.pump();
      store.save('new', 'keep me', const []);
      await tester.pump(const Duration(seconds: 1));
      expect(attempts, 1);
      expect(saved, isNull);
      await hide(tester);
      expect(attempts, 2);
      expect(jsonDecode(saved!)['new']['t'], 'keep me');
      await hide(tester);
      expect(attempts, 2);
    });
  }

  testWidgets('hide cannot race a slower write of an older draft', (tester) async {
    final first = Completer<void>();
    final saved = <String>[];
    var attempts = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(prefs, (call) async {
      if (call.method == 'getAll') return <String, Object>{};
      if (call.method != 'setString') throw StateError(call.method);
      if (++attempts == 1) await first.future;
      saved.add(jsonDecode(call.arguments['value'] as String)['new']['t'] as String);
      return true;
    });
    final store = ProviderContainer.test().read(draftStoreProvider.notifier);
    await tester.pump();
    store.save('new', 'old', const []);
    await tester.pump(const Duration(milliseconds: 400));
    expect(attempts, 1);
    store.save('new', 'latest', const []);
    await hide(tester);
    first.complete();
    await tester.pump();
    expect(saved, ['old', 'latest']);
  });
}
