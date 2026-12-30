import 'dart:convert';
import 'dart:typed_data';

import 'package:dsh_app/state/chat/attachments.dart';
import 'package:dsh_app/state/chat/draft_store.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer.test();
  });

  void seed(Map<String, Object?> rows) {
    SharedPreferences.setMockInitialValues({DraftStore.preferenceKey: jsonEncode(rows)});
  }

  Future<Map<String, dynamic>> saved() async {
    final prefs = await SharedPreferences.getInstance();
    return jsonDecode(prefs.getString(DraftStore.preferenceKey)!) as Map<String, dynamic>;
  }

  testWidgets('one bad row cannot hide the other drafts or drop them on the next save', (tester) async {
    seed({
      'one': {'t': 'first', 'at': 100},
      'bad': {'t': 3, 'at': 120},
      'no-time': {'t': 'missing timestamp'},
      'bad-time': {'t': 'invalid timestamp', 'at': 9000000000000000},
      'two': {'t': 'second\ufffd\u0000', 'at': 200},
    });
    final store = container.read(draftStoreProvider.notifier);
    await tester.pump();
    final drafts = container.read(draftStoreProvider).drafts;
    expect(drafts.keys.take(2), ['two', 'one']);
    expect(drafts['two']?.text, 'second');
    expect(drafts['no-time']?.text, 'missing timestamp');
    expect(drafts['bad-time']?.text, 'invalid timestamp');
    store.save('three', 'third', const []);
    await store.flush();
    expect((await saved()).keys, unorderedEquals(['one', 'two', 'three', 'no-time', 'bad-time']));
  });

  testWidgets('an explicit clear during restore wins without deleting untouched conversations', (tester) async {
    seed({
      'new': {'t': 'old draft', 'at': 100},
      'other': {'t': 'keep this', 'at': 200},
    });
    final store = container.read(draftStoreProvider.notifier);
    store.clear('new');
    store.save('other', '', const []);
    await tester.pump(const Duration(milliseconds: 500));
    expect(container.read(draftStoreProvider).drafts.keys, ['other']);
    expect((await saved()).keys, ['other']);
  });

  testWidgets('backgrounding before the debounce saves the newest text and keeps deletions', (tester) async {
    seed({
      'old': {'t': 'removed', 'at': 100},
    });
    final store = container.read(draftStoreProvider.notifier);
    await tester.pump();
    store.forget('old');
    store.save('new', 'a', const []);
    store.save('new', 'ab', const []);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    final rows = await saved();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 500));
    expect(rows.keys, ['new']);
    expect(rows['new']['t'], 'ab');
  });

  testWidgets('restoration keeps the most recent texts and never persists attachments', (tester) async {
    seed({
      'undated': {'t': 'no date'},
      for (var i = 1; i <= DraftStore.limit; i++) 'row-$i': {'t': 'text $i', 'at': i},
    });
    final store = container.read(draftStoreProvider.notifier);
    store.forget('row-1');
    store.save('row-1', 'late save', const []);
    store.save('new', 'message', [
      DraftAttachment(name: 'example.txt', bytes: Uint8List.fromList([65])),
    ]);
    await store.flush();
    await tester.pump();
    final rows = await saved();
    expect(rows, hasLength(DraftStore.limit));
    expect(rows.containsKey('undated'), isFalse);
    expect(rows.containsKey('row-1'), isFalse);
    expect(rows['new'].keys, unorderedEquals(['t', 'at']));
    expect(rows['new']['t'], 'message');
    expect(container.read(draftStoreProvider).drafts['new']?.attachments, hasLength(1));
  });

  testWidgets('hide during restore preserves another conversation and respects rapid clear and delete', (tester) async {
    seed({
      'bad': false,
      'untouched': {'t': 'preserved', 'at': 'unknown'},
      'gone': {'t': 'remove me', 'at': 40},
      'new': {'t': 'old text', 'at': 50},
      'deleted': {'t': 'deleted text', 'at': 60},
    });
    final store = container.read(draftStoreProvider.notifier);
    store.clear('gone');
    store.clear('gone');
    store.forget('deleted');
    store.save('deleted', 'late edit', const []);
    store.clear('new');
    store.save('new', 'latest edit', const []);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final rows = await saved();
    expect(rows.keys, unorderedEquals(['new', 'untouched']));
    expect(rows['new']['t'], 'latest edit');
    expect(rows['untouched']['t'], 'preserved');
  });
}
