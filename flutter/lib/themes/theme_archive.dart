import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

const packJsonCap = 256 * 1024;
const packArchiveByteCap = 64 * 1024 * 1024;

class PackArchiveException implements Exception {
  const PackArchiveException(this.code, [this.path]);
  final String code;
  final String? path;
  @override
  String toString() => 'PackArchiveException($code${path == null ? '' : ': $path'})';
}

/// Bounded ZIP reader used by theme pack validation. Entry paths are checked
/// before any archive content is exposed.
class PackArchive {
  PackArchive._(this._files);
  final Map<String, ArchiveFile> _files;

  Set<String> get fileNames => Set.unmodifiable(_files.keys);

  List<String> manifestPaths(String basename) =>
      _files.keys.where((n) => n == basename || (n.endsWith('/$basename') && n.split('/').length == 2)).toList();

  static PackArchive read(Uint8List bytes) {
    if (bytes.isEmpty || bytes.length > packArchiveByteCap) {
      throw PackArchiveException('archive-size');
    }
    final List<ArchiveFile> files;
    try {
      files = ZipDecoder().decodeBytes(bytes, verify: true).files;
    } on Object {
      throw PackArchiveException('archive-zip');
    }
    final out = <String, ArchiveFile>{};
    for (final file in files) {
      final name = file.name;
      if (file.isFile && (name.startsWith('/') || name.split('/').contains('..'))) {
        throw PackArchiveException('archive-path', 'entry');
      }
      if (!file.isFile || out.containsKey(name)) {
        throw PackArchiveException('archive-path', name);
      }
      out[name] = file;
    }
    return PackArchive._(out);
  }

  Uint8List readFile(String name, {int? maxBytes}) {
    final file = _files[name];
    if (file == null) throw PackArchiveException('archive-missing', name);
    final content = file.content;
    if (maxBytes != null && content.length > maxBytes) throw PackArchiveException('archive-entry-too-large', name);
    return Uint8List.fromList(content);
  }
}

Object? decodePackJson(Uint8List bytes, {int maxBytes = packJsonCap}) {
  if (bytes.length > maxBytes) throw PackArchiveException('pack-size');
  try {
    return jsonDecode(utf8.decode(bytes));
  } on FormatException {
    throw PackArchiveException('json-syntax');
  }
}

String packNameAlias(String name) => name.toLowerCase();
