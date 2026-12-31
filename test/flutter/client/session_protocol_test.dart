import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'protocol_host.dart';

void main() {
  DshClient connect(ProtocolHost host) {
    final client = DshClient.withCarrier(host);
    addTearDown(client.close);
    return client;
  }

  const first = {'sessionId': 'first', 'snippet': '第一条'};
  const second = {'sessionId': 'second', 'snippet': 'Second'};
  const matches = {
    'type': 'matches',
    'items': [first],
  };
  const done = {
    'type': 'done',
    'available': true,
    'hasMore': false,
    'complete': true,
  };
  const page = {
    'hasMore': true,
    'records': [
      {
        'event': {
          'type': 'turn/start',
          'seq': 7,
          'time': 1,
          'data': {'turn': 1},
        },
      },
    ],
  };

  test('0.3 host keeps unary search and old history name', () async {
    final host = ProtocolHost('0.3.0-rc.5')
      ..respond = (endpoint, _) => endpoint == 'session/search'
          ? const RpcOk({
              'items': [first],
            })
          : const RpcOk(page);
    final client = connect(host);
    expect((await client.searchSessions('第一')).single.sessionId, 'first');
    expect((await client.history('s', throughSeq: 7)).events.single.seq, 7);
    expect(host.calls.map((c) => c.endpoint), [
      'session/search',
      'session/page',
    ]);
    expect(host.links, isEmpty);
  });

  test('0.4 history keeps both cursors and the page size', () async {
    final host = ProtocolHost('0.4.0-alpha.1')
      ..respond = (_, _) => const RpcOk(page);
    final client = connect(host);
    final result = await client.history(
      's',
      throughSeq: 20,
      beforeSeq: 10,
      maxMessages: 3,
    );
    expect(result.events.single.seq, 7);
    expect(result.hasMore, isTrue);
    expect(host.calls.single.endpoint, 'session/events');
    expect(host.calls.single.args['request'], {
      'address': {'kind': 'session', 'sessionId': 's'},
      'throughSeq': 20,
      'beforeSeq': 10,
      'maxMessages': 3,
    });
  });

  test('streamed search combines batches and preserves archived results and completion', () async {
    final host = ProtocolHost('0.4.0-rc.2')
      ..frames = (_) => [
        matches,
        {
          'type': 'matches',
          'items': [second],
        },
        {...done, 'hasMore': true},
      ];
    final result = await connect(host).searchSessionsPage('body');
    expect(result.items.map((row) => row.snippet), ['第一条', 'Second']);
    expect(result.hasMore, isTrue);
    expect(host.streams.single.endpoint, 'session/searchStream');
    expect(host.streams.single.args, {
      'request': {'query': 'body', 'archived': 'include'},
    });
  });

  test('incomplete index cannot report an exhaustive result', () async {
    final host = ProtocolHost('0.4.0-alpha.2')
      ..frames = (_) => [
        {...done, 'complete': false},
      ];
    expect((await connect(host).searchSessionsPage('warmup')).hasMore, isTrue);
  });

  test(
    'incomplete transport, disabled search, and a real miss stay distinct',
    () async {
      final host = ProtocolHost('0.4.0-rc.2')..frames = (_) => [matches];
      final client = connect(host);
      await expectLater(
        client.searchSessions('q'),
        throwsA(isA<DshProtocolException>()),
      );
      host.frames = (_) => [
        {...done, 'available': false},
      ];
      await expectLater(
        client.searchSessions('q'),
        throwsA(isA<DshRemoteException>()),
      );
      host.frames = (_) => [done];
      expect(await client.searchSessions('q'), isEmpty);
    },
  );

  test('unknown version retries only a confirmed absent endpoint', () async {
    final host = ProtocolHost(null)
      ..respond = (endpoint, _) => endpoint == 'session/events'
          ? const RpcOk(page)
          : RpcError(
              DshRemoteException('gateway/invocation-unavailable', 'missing', {
                'endpoint': endpoint,
              }),
            );
    host.frames = (_) => [matches, done];
    final client = connect(host);
    expect((await client.searchSessions('q')).single.sessionId, 'first');
    expect((await client.history('s', throughSeq: 7)).events.single.seq, 7);
    expect(host.calls.map((c) => c.endpoint), [
      'session/search',
      'session/page',
      'session/events',
    ]);
  });

  test(
    'a permission refusal is never retried under a renamed endpoint',
    () async {
      final host = ProtocolHost(null)
        ..respond = (_, _) =>
            const RpcError(DshRemoteException('denied', 'denied'));
      final client = connect(host);
      await expectLater(
        client.searchSessions('q'),
        throwsA(isA<DshRemoteException>()),
      );
      await expectLater(
        client.history('s', throughSeq: 7),
        throwsA(isA<DshRemoteException>()),
      );
      expect(host.calls.length, 2);
      expect(host.streams, isEmpty);
    },
  );
}
