import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dsh_app/update/downloader.dart';
import 'package:dsh_app/update/release.dart';
import 'package:dsh_app/update/update_config.dart';
import 'package:dsh_app/update/update_http.dart';
import 'package:flutter_test/flutter_test.dart';

const _bytes = [1, 2, 3, 4, 5, 6];

// The patch worker requests the installed file path after download verification.
class _InstalledApk extends Fake implements File {
  _InstalledApk(this.file, this.onRead);
  final File file;
  final void Function() onRead;

  @override
  String get path {
    onRead();
    return file.path;
  }
}

class _Source implements UpdateHttp {
  final ranges = <String?>[];
  List<int> bytes = _bytes;
  bool ignoreRange = false;
  bool offline = false;
  bool missing = false;
  bool dropFull = false;
  final hosts = <String>[];

  @override
  Future<UpdateHttpResponse> get(
    Uri url, {
    Map<String, String> headers = const {},
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final range = headers['range'];
    ranges.add(range);
    hosts.add(url.host);
    if (dropFull && range == null) throw const SocketException('offline');
    if (url.host == 'second.invalid') bytes = _bytes;
    if (offline) throw const SocketException('offline');
    if (missing) {
      return UpdateHttpResponse(status: 404, headers: const {}, contentLength: 0, body: const Stream.empty());
    }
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

  Future<DownloadOutcome> download({
    int retries = 2,
    CancelToken? cancel,
    bool second = false,
    void Function()? onVerifying,
  }) => ApkDownloader(http: source, directory: directory, retriesPerUrl: retries).download(
    fileName: 'update.bin',
    sha256: sha256.convert(_bytes).toString(),
    expectedSize: _bytes.length,
    cancel: cancel,
    onVerifying: onVerifying,
    urls: [
      DownloadUrl(Uri.https('example.invalid', 'update.bin'), mirrorId: null, label: 'test'),
      if (second) DownloadUrl(Uri.https('second.invalid', 'update.bin'), mirrorId: 'second', label: 'second'),
    ],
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

  for (final offline in [true, false]) {
    final failure = offline ? DownloadFailure.network : DownloadFailure.unavailable;
    test('a bad local part does not mask a subsequent $failure', () async {
      await part.writeAsBytes(List.filled(_bytes.length, 9));
      source
        ..offline = offline
        ..missing = !offline;
      final result = await download(retries: 0);
      expect(source.ranges, [null]);
      expect(await directory.list().toList(), isEmpty);
      expect((result as DownloadFailed).failure, failure);
    });
  }

  test('a stale prefix followed by a failed full retry reports the network failure', () async {
    await part.writeAsBytes([9, 9]);
    source.dropFull = true;
    final result = await download();
    expect(source.ranges, ['bytes=2-', null]);
    expect((result as DownloadFailed).failure, DownloadFailure.network);
  });

  test('a failed full retry falls through to the next mirror with no stale prefix', () async {
    await part.writeAsBytes([9, 9]);
    source.bytes = [1, 2, 3, 4, 5, 9];
    final result = await download(second: true) as DownloadDone;
    expect(source.hosts, ['example.invalid', 'example.invalid', 'second.invalid']);
    expect(source.ranges, ['bytes=2-', null, null]);
    expect(result.from?.mirrorId, 'second');
    expect(await result.file.readAsBytes(), _bytes);
  });

  for (final location in ['target', 'part', 'network']) {
    test('cancelling while verifying $location never reports a completed download', () async {
      final cancel = CancelToken();
      if (location == 'target') await File('${directory.path}/update.bin').writeAsBytes(_bytes);
      if (location == 'part') await part.writeAsBytes(_bytes);
      final result = await download(cancel: cancel, onVerifying: cancel.cancel);
      expect(result, isA<DownloadCancelled>());
      expect(source.ranges, location == 'network' ? [null] : isEmpty);
      final retry = await download() as DownloadDone;
      expect(retry.from, isNull);
      expect(await retry.file.readAsBytes(), _bytes);
    });
  }

  for (final valid in [true, false]) {
    test('cancellation during patch application overrides the result (valid=$valid)', () async {
      final cancel = CancelToken();
      final base = await File('${directory.path}/base.apk').writeAsBytes([7]);
      final from = sha256.convert([7]);
      final to = sha256.convert(_bytes);
      final size = [0, 0, 0, 0, 0, 0, 0, _bytes.length];
      final patch = [...'DSHDLT01'.codeUnits, ...from.bytes, ...to.bytes, ...size, 2, ...size, ..._bytes, if (valid) 0];
      await File('${directory.path}/cached.patch').writeAsBytes(patch);
      final result = await ApkDownloader(http: source, directory: directory).downloadPatched(
        patch: ReleasePatch(
          from: from.toString(),
          name: 'cached.patch',
          size: patch.length,
          sha256: sha256.convert(patch).toString(),
        ),
        base: _InstalledApk(base, cancel.cancel),
        fileName: 'update.bin',
        sha256: to.toString(),
        expectedSize: _bytes.length,
        urls: const [],
        cancel: cancel,
      );
      expect(cancel.isCancelled, isTrue);
      expect(result, isA<DownloadCancelled>());
      expect(await File('${directory.path}/cached.patch').exists(), isFalse);
      expect(await File('${directory.path}/update.bin').exists(), valid);
      if (valid) expect(await download(), isA<DownloadDone>());
      expect(source.ranges, isEmpty);
    });
  }

  test('pre-cancellation preserves an existing prefix without contacting a mirror', () async {
    await part.writeAsBytes([1, 2]);
    expect(await download(cancel: CancelToken()..cancel()), isA<DownloadCancelled>());
    expect(source.ranges, isEmpty);
    expect(await part.readAsBytes(), [1, 2]);
  });
}
