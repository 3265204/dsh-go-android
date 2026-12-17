import 'dart:convert';
import 'dart:io';

import 'package:dsh_app/links/page_links.dart';
import 'package:dsh_app/ui/app_navigation.dart';
import 'package:dsh_app/ui/settings/index/spots.dart';
import 'package:dsh_app/ui_config/ui_skill.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const root = 'assets/skills/$guideSkillName';
  Future<String> read(String key) => File(key).readAsString();

  test('the Android guide ships only indexed pages in both languages', () async {
    final manifest = jsonDecode(await read('$root/manifest.json')) as Map;
    final files = Map<String, String>.from(manifest['files'] as Map);
    final bundle = await loadUiSkillBundle(read, guideSkillName, 'android');
    expect(isManagedUiSkill(bundle.skillMd), isTrue);
    expect(bundle.files.length, files.length);
    final packaged = Directory(root).listSync().map((f) => f.uri.pathSegments.last);
    expect(packaged, unorderedEquals([...files.keys, 'manifest.json']));
    final index = bundle.files['README.md']!;
    for (final path in bundle.files.keys.where((p) => p.contains('/'))) {
      final page = path.split('/').last;
      expect(index, contains(']($path)'));
      expect(bundle.files.keys, containsAll(['en/$page', 'zh/$page']));
      expect(page, isNot(isIn(['06-pets.md', '13-tavern.md', '19-companion.md'])));
    }
  });

  test('the guide links to existing chapters and openable Android pages', () async {
    final bundle = await loadUiSkillBundle(read, guideSkillName, 'android');
    final links = RegExp(r'\]\(([^)]+)\)');
    for (final entry in bundle.files.entries) {
      for (final match in links.allMatches(entry.value)) {
        final uri = Uri.parse(match[1]!);
        final reason = '${entry.key}: $uri';
        if (uri.scheme == 'https') continue;
        if (uri.scheme == 'dshgo') {
          final id = pageLinkId(uri);
          expect(id, isNotNull, reason: reason);
          expect(SettingsIndex.ohosOnlyLink(id!), isFalse, reason: reason);
          expect(pageForId(id, null), isNotNull, reason: reason);
        } else {
          final path = Uri.parse(entry.key).resolveUri(uri).path;
          expect(bundle.files.keys, contains(path), reason: reason);
        }
      }
    }
  });
}
