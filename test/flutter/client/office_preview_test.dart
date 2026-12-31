import 'dart:io';

import 'package:dsh_app/state/content/artifact_files.dart';
import 'package:dsh_app/state/content/artifacts.dart';
import 'package:dsh_app/state/engine/connection_state.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'protocol_host.dart';

class _OfficeHost extends ProtocolHost {
  _OfficeHost(this.endpoints) : super('0.4.0-rc.2');

  final Set<String> endpoints;

  @override
  bool allowsEndpoint(String endpoint) => !endpoint.startsWith('office') || endpoints.contains(endpoint);
}

void main() {
  const current = 'officeKit/render';
  const legacy = 'officeToPdf/render';
  const doc = Artifact(path: '/workspace/纪要.docx', origin: ArtifactOrigin.written, turn: 1);

  ArtifactFiles preview(_OfficeHost host, {Directory? cache}) {
    final client = DshClient.withCarrier(host);
    addTearDown(client.close);
    return ArtifactFiles(
      connection: HostConnection(client: client, isLocal: false, hostId: 'test'),
      channel: const FilesChannel(),
      cacheRoot: cache == null ? null : () async => cache,
    );
  }

  for (final endpoint in [current, legacy]) {
    test('$endpoint alone supports cached Office previews', () async {
      final dir = await Directory.systemTemp.createTemp('preview-');
      addTearDown(() => dir.delete(recursive: true));
      var version = 'first';
      final host = _OfficeHost({endpoint});
      host.respond = (method, args) {
        if (method == 'session/projections')
          return const RpcOk({
            'values': {'workingDirectory': '/workspace', 'workingDirectoryHost': null},
          });
        if (method == 'workspaceFiles/stat') return RpcOk({'absolutePath': doc.path, 'version': version});
        expect(method, endpoint);
        expect(args, {'workspaceFileScopeId': 's', 'path': doc.path, 'priority': 'foreground'});
        return const RpcOk({'data': 'JVBERi0='});
      };
      final files = preview(host, cache: dir);
      expect(files.canConvertOffice, isTrue);
      final pdf = await files.officePdf('s', doc);
      expect(pdf.path, endsWith('纪要.pdf'));
      expect(await pdf.readAsString(), '%PDF-');
      await files.officePdf('s', doc);
      expect(host.calls.where((c) => c.endpoint == endpoint), hasLength(1));
      version = 'updated';
      await files.officePdf('s', doc);
      expect(host.calls.where((c) => c.endpoint == endpoint), hasLength(2));
    });
  }

  test('a restricted connection without either renderer does not offer previews', () async {
    final host = _OfficeHost({});
    final files = preview(host);
    expect(files.canConvertOffice, isFalse);
    await expectLater(files.officePdf('s', doc), throwsA(isA<ArtifactError>()));
    expect(host.calls, isEmpty);
  });

  test('an absent current endpoint falls back to the legacy renderer once', () async {
    final host = _OfficeHost({current, legacy})
      ..respond = (method, _) => method == current
          ? const RpcError(DshRemoteException('gateway/invocation-unavailable', 'absent', {'endpoint': current}))
          : const RpcOk({'data': 'JVBERi0='});
    final client = preview(host).connection!.client;
    final result = await client.renderOfficePdf('s', doc.path);
    expect(result.pdf, isNotEmpty);
    expect(host.calls.map((c) => c.endpoint), [current, legacy]);
  });

  test('a rendering failure does not retry on the legacy service', () async {
    final host = _OfficeHost({current, legacy})
      ..respond = (_, _) => const RpcError(DshRemoteException('office-kit/invalid-input', 'invalid file'));
    final client = preview(host).connection!.client;
    await expectLater(client.renderOfficePdf('s', doc.path), throwsA(isA<DshRemoteException>()));
    expect(host.calls.single.endpoint, current);
  });
}
