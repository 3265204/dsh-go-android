import 'dart:convert';

import 'package:archive/archive.dart' show ZipDecoder;
import 'package:dsh_app/diagnostics/zip_writer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('emits explicit parent directories once and retains file payloads', () {
    final zip = ZipDecoder().decodeBytes(
      buildZip([
        const ZipEntry('README.txt', []),
        ZipEntry('phone/detail/a.txt', utf8.encode('a')),
        ZipEntry('phone/b.txt', utf8.encode('b')),
        ZipEntry('model/events.json', utf8.encode('{}')),
      ], modified: DateTime.utc(2026, 12, 17)),
      verify: true,
    );
    expect(
      zip.files.where((entry) => !entry.isFile).map((entry) => entry.name.replaceFirst(RegExp(r'/$'), '')),
      unorderedEquals(['phone', 'phone/detail', 'model']),
    );
    expect({for (final entry in zip.files.where((entry) => entry.isFile)) entry.name: utf8.decode(entry.content)}, {
      'README.txt': '',
      'phone/detail/a.txt': 'a',
      'phone/b.txt': 'b',
      'model/events.json': '{}',
    });
  });
}
