import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dsh_app/l10n/l10n.dart';
import 'package:dsh_app/state/chat/attachments.dart';
import 'package:dsh_app/state/chat/chat_state.dart';
import 'package:dsh_app/state/engine/connection_state.dart';
import 'package:dsh_app/state/session/session_detail_state.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Engine extends DshConnection {
  _Engine() : super(Uri.parse('http://127.0.0.1'));
  final uploads = <String>[];
  final prompts = <Map<String, Object?>>[];
  int binaryStatus = 200;
  int inlineCalls = 0;
  bool omitReceipt = false;

  DshHttpResponse _reply(int status, Object body) =>
      DshHttpResponse(status, 'application/json', utf8.encode(jsonEncode(body)));

  @override
  Future<DshHttpResponse> postBytes(
    String path,
    List<int> bytes, {
    Map<String, String>? query,
    String contentType = 'application/octet-stream',
    Duration? timeout,
    bool followRedirects = true,
    int? maxResponseBytes,
    DshHttpAbort? abort,
  }) async {
    expect(path, '/api/session/uploadFileBinary');
    expect(query!['sessionId'], 's');
    expect(followRedirects, isFalse);
    uploads.add(query['name']!);
    return _reply(binaryStatus, {
      'ok': true,
      'value': {if (!omitReceipt) 'receiptId': 'r${uploads.length}'},
    });
  }

  @override
  Future<DshHttpResponse> postJson(String path, Object? body, {Duration? timeout}) async {
    final rpc = body as Map;
    final args = rpc['payload']['args'] as Map;
    final request = args['request'] as Map<String, Object?>;
    final result = <String, Object?>{'ok': true};
    if (path == '/api/fileUploads/upload') {
      inlineCalls++;
      expect(args['agentId'], 's');
      expect(request, {'name': 'note.txt', 'data': 'AQI='});
      result['value'] = {'receiptId': 'inline'};
    } else {
      expect(path, '/api/session/prompt');
      prompts.add(request);
      if ((request['content'] as List).any((item) => item['type'] == 'image')) {
        result['ok'] = false;
        result['error'] = {
          'code': 'session/attachment-invalid',
          'message': 'Text only',
          'details': {'reason': 'MODEL_DOES_NOT_SUPPORT_IMAGES'},
        };
      }
    }
    return _reply(200, {'type': 'server-response', 'rpcId': rpc['rpcId'], 'result': result});
  }
}

class _Client extends DshClient {
  _Client(super.connection);
  final events = StreamController<DshEvent>.broadcast(sync: true);
  bool allowFiles = true;

  @override
  bool supportsEndpoint(String endpoint) => endpoint != 'fileUploads/upload' || allowFiles;

  @override
  Stream<DshEvent> watch(String sessionId, {WatchOptions options = const WatchOptions()}) => events.stream;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final provider = chatProvider('s');
  final file = DraftAttachment.sniff('note.txt', Uint8List.fromList([1, 2]));
  final image = DraftAttachment.sniff('photo.jpg', Uint8List.fromList([0xff, 0xd8, 0xff]));
  late _Engine engine;
  late _Client client;
  late ChatController chat;
  late ProviderContainer container;

  setUp(() {
    engine = _Engine();
    client = _Client(engine);
    addTearDown(client.close);
    addTearDown(client.events.close);
    container = ProviderContainer(
      overrides: [
        activeConnectionProvider.overrideWithValue(AsyncData(HostConnection(client: client, isLocal: true))),
        sessionPanelsProvider('s').overrideWithBuild((_, _) => SessionPanels.empty),
      ],
    );
    addTearDown(container.dispose);
    container.listen(provider, (_, _) {});
    chat = container.read(provider.notifier);
    client.events.add(SessionSnapshotEvent.fromJson('s', const {}));
  });

  test('text-only refusal reuses the same request and the original file receipt', () async {
    expect(await chat.send('read', attachments: [file, image]), isTrue);
    expect(engine.uploads, ['note.txt', 'photo.jpg']);
    expect(engine.inlineCalls, 0);
    expect(engine.prompts, hasLength(2));
    expect(engine.prompts.last['requestId'], engine.prompts.first['requestId']);
    expect(engine.prompts.last['content'], [
      {'type': 'text', 'text': 'read'},
      {'type': 'file', 'receiptId': 'r1'},
      {'type': 'file', 'receiptId': 'r2'},
    ]);
    expect(container.read(provider).notice, appL10n.stateChatTextOnlyModel);
  });

  test('no upload capability never drops a file or resends a rejected image as text', () async {
    client.allowFiles = false;
    expect(await chat.send('read', attachments: [file]), isFalse);
    expect(engine.prompts, isEmpty);
    expect(await chat.send('read', attachments: [image]), isFalse);
    expect(engine.prompts, hasLength(1));
    expect(engine.uploads, isEmpty);
    expect(engine.inlineCalls, 0);
    expect(container.read(provider).error, appL10n.stateChatImageModelRequired);
  });

  test('a missing binary endpoint can stage via the inline RPC', () async {
    engine.binaryStatus = 404;
    expect(await chat.send('', attachments: [file]), isTrue);
    expect(engine.inlineCalls, 1);
    expect(engine.prompts.single['content'], [
      {'type': 'file', 'receiptId': 'inline'},
    ]);
  });

  test('a missing receipt cannot trigger a second upload or a partial prompt', () async {
    engine.omitReceipt = true;
    expect(await chat.send('read', attachments: [file]), isFalse);
    expect(engine.uploads, ['note.txt']);
    expect(engine.inlineCalls, 0);
    expect(engine.prompts, isEmpty);
    expect(container.read(provider).error, appL10n.stateAttachmentUploadFailed);
  });
}
