import 'dart:async';
import 'dart:io';

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/links/share_intake.dart';
import 'package:dsh_app/state/chat/compose_inbox.dart';
import 'package:dsh_app/ui/web/web_file_chooser.dart';
import 'package:dsh_app/ui/web/web_view_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('shares retain good files, report size errors and release the Android cache', () async {
    final slot = Directory.systemTemp.createTempSync('share-');
    addTearDown(() {
      if (slot.existsSync()) slot.deleteSync(recursive: true);
    });
    final good = File('${slot.path}/good.txt')..writeAsStringSync('ok');
    final large = File('${slot.path}/large.txt')..writeAsStringSync('large');
    final share = IncomingShare.parse({
      'text': 'question',
      'files': [
        {'path': large.path, 'name': 'large.txt', 'size': 1},
        {'path': good.path, 'name': 'good.txt'},
      ],
      'skipped': [
        {'reason': 'too_large', 'name': 'skipped.txt'},
      ],
    })!;
    final request = await ComposeRequest.fromShare(share, maxBytes: 4, heldBytes: 2);
    expect(request.text, 'question');
    expect(request.attachments.single.name, 'good.txt');
    expect(request.attachments.single.bytes, 'ok'.codeUnits);
    expect(request.problems, [appL10n.stateShareNamedFileTooLarge('skipped.txt'), appL10n.stateAttachmentTotalLimit]);
    expect(slot.existsSync(), isFalse);
  });

  test('Android file selection rejects cancellation, stale replies and private file paths', () async {
    const channel = MethodChannel('dsh/web-files');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final chooser = WebFileChooser();
    addTearDown(() {
      chooser.dispose();
      messenger.setMockMethodCallHandler(channel, null);
    });
    const params = FileSelectorParams(isCaptureEnabled: false, acceptTypes: [], mode: FileSelectorMode.open);
    Future<List<String>> pick() =>
        chooser.choose(params, webViewId: 8, currentUrl: () async => 'https://example.test/');
    const uri = 'content://documents/item';
    final requested = Completer<void>();
    final reply = Completer<List<String>>();
    Object? owner;
    final cancelled = Completer<Object?>();
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'cancel') {
        cancelled.complete(call.arguments['owner']);
        return null;
      }
      owner = call.arguments['owner'];
      requested.complete();
      return reply.future;
    });
    final pending = pick();
    await requested.future;
    chooser.invalidate();
    expect(await cancelled.future, owner);
    reply.complete([uri]);
    expect(await pending, isEmpty);
    for (final answer in [
      null,
      <String>[],
      ['file:///private/local'],
      [uri],
    ]) {
      messenger.setMockMethodCallHandler(channel, (_) async => answer);
      expect(await pick(), answer?.firstOrNull == uri ? [uri] : isEmpty);
    }
  });

  test('retiring a web host settles all outstanding shares without replay', () async {
    final link = DshWebLink();
    final first = link.compose('one');
    final second = link.compose('two');
    link.retire();
    final results = await Future.wait([first, second, link.compose('three')]).timeout(const Duration(seconds: 1));
    for (final result in results) {
      expect(result.text, isFalse);
      expect(result.files, 0);
    }
  });
}
