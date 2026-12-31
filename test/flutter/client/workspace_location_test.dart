import 'dart:async';

import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'protocol_host.dart';

void main() {
  DshClient connect(ProtocolHost host) {
    final client = DshClient.withCarrier(host);
    addTearDown(client.close);
    return client;
  }

  for (final version in [null, '0.3.0-rc.4', '0.3.0-rc.5', '0.4.0-alpha.1']) {
    test(
      'legacy host $version retains path-only requests without a projection call',
      () async {
        final host = ProtocolHost(version)..respond = (_, _) => const RpcOk({});
        final client = connect(host);
        await client.listWorkspace('s', '');
        await client.statFile('s', 'a.txt');
        expect(host.calls.map((c) => c.args), [
          {'workspaceFileScopeId': 's', 'path': '.'},
          {'workspaceFileScopeId': 's', 'path': 'a.txt'},
        ]);
      },
    );
  }

  test('current host resolves all previews, download windows and watches at their source', () async {
    final host = ProtocolHost('0.4.0-rc.2');
    Object? remote;
    host.respond = (endpoint, args) {
      if (endpoint == 'session/projections') {
        return RpcOk({
          'values': {
            'workingDirectory': '/a b',
            'workingDirectoryHost': remote,
          },
        });
      }
      return const RpcOk({
        'version': 'same',
        'bytes': 1,
        'data': [42],
        'eof': true,
      });
    };
    host.frames = (_) => [
      {'kind': 'ready'},
    ];
    final client = connect(host);
    await client.mux.ready();
    await client.listWorkspace('s', '');
    await client.readWorkspaceText('s', '中文.txt');
    await client.readWorkspaceWindow('s', '/absolute', length: 10);
    remote = {'id': 'runner', 'cwd': r'C:\repo'};
    expect(await client.readFileBytes('s', 'two words'), [42]);
    expect(
      await client.watchWorkspace('s', 'file').first,
      isA<DshWorkspaceWatchReady>(),
    );
    final fileCalls = host.calls
        .where((c) => c.endpoint.startsWith('workspaceFiles/'))
        .toList();
    expect(fileCalls.map((c) => c.args['location']), [
      {'path': '/a b'},
      {'path': '/a b/中文.txt'},
      {'path': '/absolute'},
      {'path': r'C:\repo\two words', 'hostId': 'runner'},
      {'path': r'C:\repo\two words', 'hostId': 'runner'},
    ]);
    expect(
      fileCalls.every(
        (c) =>
            !c.args.containsKey('path') &&
            c.args['workspaceFileScopeId'] == 's',
      ),
      isTrue,
    );
    expect(host.streams.single.args, {
      'workspaceFileScopeId': 's',
      'location': {'path': r'C:\repo\file', 'hostId': 'runner'},
    });
  });

  test('missing execution-host identity, root or session cannot fall back to another host', () async {
    final host = ProtocolHost('0.4.0-alpha.2');
    final client = connect(host);
    for (final value in [
      null,
      {
        'values': {
          'workingDirectoryHost': {'cwd': '/remote'},
        },
      },
      {
        'values': {
          'workingDirectoryHost': {'id': 'remote', 'cwd': 'relative'},
        },
      },
      {
        'values': {'workingDirectory': 'not absolute'},
      },
    ]) {
      host.respond = (_, _) => RpcOk(value);
      await expectLater(
        client.listWorkspace('s', ''),
        throwsA(isA<DshRemoteException>()),
      );
    }
    expect(
      host.calls.every((c) => c.endpoint == 'session/projections'),
      isTrue,
    );
  });

  test(
    'cancelling during projection lookup never opens a late watch',
    () async {
      final started = Completer<void>();
      final result = Completer<RpcResult>();
      final host = ProtocolHost('0.4.0-rc.2')
        ..respond = (_, _) {
          started.complete();
          return result.future;
        };
      final client = connect(host);
      await client.mux.ready();
      final watch = client
          .watchWorkspace('s', '')
          .listen((_) => fail('late watch'));
      await started.future;
      await watch.cancel();
      result.complete(
        const RpcOk({
          'values': {
            'workingDirectory': '/example',
            'workingDirectoryHost': null,
          },
        }),
      );
      await Future<void>.delayed(Duration.zero);
      expect(host.streams, isEmpty);
    },
  );
}
