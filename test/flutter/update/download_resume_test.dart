import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dsh_app/update/downloader.dart';
import 'package:dsh_app/update/update_config.dart';
import 'package:dsh_app/update/update_http.dart';
import 'package:flutter_test/flutter_test.dart';

const _bytes = [1, 2, 3, 4, 5, 6];

class _Source implements UpdateHttp {
  final ranges = <String?>[];
  List<int> bytes = _bytes;
  bool ignoreRange = false;

  @override
  Future<UpdateHttpResponse> get(
    Uri url, {
    Map<String, String> headers = const {},
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final range = headers['range'];
    ranges.add(range);
    final offset = range == null || ignoreRange ? 0 : int.parse(range.substring(6, range.length - 1));
    return UpdateHttpResponse(
      status: offset == 0 ? 200 : 206,
      headers: {if (offset != 0) 'content-range': 'bytes $offset-${bytes.length - 1}/${bytes.length}'},
      contentLength: bytes.length - offset,
      body: Stream.value(bytes.sublist(offset)),
    );
  }
}

void main() {
  late Directory directory;
  late File part;
  late _Source source;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('dsh-download-');
    addTearDown(() => directory.delete(recursive: true));
    part = File('${directory.path}/update.bin.part');
    source = _Source();
  });

  Future<DownloadOutcome> download({int retries = 2}) =>
      ApkDownloader(http: source, directory: directory, retriesPerUrl: retries).download(
        fileName: 'update.bin',
        sha256: sha256.convert(_bytes).toString(),
        expectedSize: _bytes.length,
        urls: [DownloadUrl(Uri.https('example.invalid', 'update.bin'), mirrorId: null, label: 'test')],
      );

  test('a valid prefix is reused with one range request', () async {
    await part.writeAsBytes([1, 2]);
    final result = await download();
    expect(result, isA<DownloadDone>());
    expect(await (result as DownloadDone).file.readAsBytes(), _bytes);
    expect(source.ranges, ['bytes=2-']);
  });

  test('a complete valid part is reused without attributing it to a mirror', () async {
    await part.writeAsBytes(_bytes);
    final result = await download(retries: 0) as DownloadDone;
    expect(result.from, isNull);
    expect(await result.file.readAsBytes(), _bytes);
    expect(source.ranges, isEmpty);
  });

  test('a corrupt prefix can recover from the same source without a second tap', () async {
    await part.writeAsBytes([9, 9]);
    final result = await download();
    expect(result, isA<DownloadDone>());
    expect(await (result as DownloadDone).file.readAsBytes(), _bytes);
    expect(source.ranges, ['bytes=2-', null]);
  });

  test('an invalid full length partial file does not consume the only source', () async {
    await part.writeAsBytes([9, 9, 9, 9, 9, 9]);
    expect(await download(retries: 0), isA<DownloadDone>());
    expect(source.ranges, [null]);
  });

  test('a fresh retry after a bad resume is also verified', () async {
    await part.writeAsBytes([9, 9]);
    source.bytes = [1, 2, 3, 4, 5, 9];
    final result = await download();
    expect((result as DownloadFailed).failure, DownloadFailure.checksum);
    expect(source.ranges, ['bytes=2-', null]);
    expect(await directory.list().toList(), isEmpty);
  });

  test('a wrong full response is rejected without retrying it as a stale prefix', () async {
    await part.writeAsBytes([1, 2]);
    source
      ..ignoreRange = true
      ..bytes = [1, 2, 3, 4, 5, 9];
    final result = await download();
    expect((result as DownloadFailed).failure, DownloadFailure.checksum);
    expect(source.ranges, ['bytes=2-']);
    expect(await directory.list().toList(), isEmpty);
  });

  test('a failed resume respects the retry budget and never hands over corrupt bytes', () async {
    await part.writeAsBytes([9, 9]);
    final result = await download(retries: 0);
    expect((result as DownloadFailed).failure, DownloadFailure.checksum);
    expect(source.ranges, ['bytes=2-']);
    expect(await directory.list().toList(), isEmpty);
  });
}
