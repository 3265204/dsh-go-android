import 'dart:convert';

import 'package:crypto/crypto.dart';

/// The source of a *display* snapshot. No endpoint token, password, header or
/// credential value is retained. The format version separates future DTOs.
class ReadListIdentity {
  const ReadListIdentity(this.digest);

  factory ReadListIdentity.of(List<Object?> fields) =>
      ReadListIdentity(sha256.convert(utf8.encode(jsonEncode([1, ...fields]))).toString());

  final String digest;

  @override
  bool operator ==(Object other) => other is ReadListIdentity && digest == other.digest;
  @override
  int get hashCode => digest.hashCode;
}

enum ReadListKind { models, providers, plugins, sessions }

typedef ReadListKey = ({ReadListIdentity identity, ReadListKind kind, String workspace});

ReadListKey? readListKey(ReadListIdentity? identity, ReadListKind kind, [String workspace = 'profile-global']) =>
    identity == null || workspace.length > 256 ? null : (identity: identity, kind: kind, workspace: workspace);
