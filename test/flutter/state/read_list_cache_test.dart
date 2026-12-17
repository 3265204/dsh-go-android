import 'dart:convert';

import 'package:dsh_app/state/plugins/plugins_state.dart' as plugins;
import 'package:dsh_app/state/plugins/providers_state.dart' as providers;
import 'package:dsh_app/state/session/read_list_cache.dart';
import 'package:dsh_app/state/session/read_list_identity.dart' show ReadListIdentity;
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cached provider rows preserve health, not raw settings', () {
    const source = providers.ProvidersSnapshot(
      supported: true,
      providers: [
        providers.CustomProvider(
          id: 'example',
          displayName: 'Example',
          baseUrl: 'https://private.example',
          headers: {'x-test': 'not-for-cache'},
          apiKeyEnv: 'PRIVATE_ENV',
        ),
      ],
      diagnostics: {'example': 'raw diagnostic'},
    );

    final projection = CachedProviders(source);
    expect(projection.rows.single.health, providers.ProviderHealth.misconfigured);
    expect(projection.rows.single.name, 'Example');
    final json = jsonEncode(projection.toJson());
    for (final raw in ['private.example', 'not-for-cache', 'PRIVATE_ENV', 'raw diagnostic']) {
      expect(json, isNot(contains(raw)));
    }
  });

  test('plugin classification is captured before the read-only copy strips live metadata', () {
    const bundle = PluginBundle(
      name: 'broken-bundle',
      enabled: true,
      removable: true,
      source: 'local-path',
      error: PluginManagerError('not-bundle', diagnostic: 'raw detail'),
    );

    final row = CachedPlugins(const [bundle]).rows.single;
    expect(row.group, plugins.BundleGroup.installed);
    expect(row.group, plugins.bundleGroup(bundle));
    expect(row.bundle.removable, isFalse);
    expect(row.bundle.readOnlyReason, 'display-snapshot');
    expect(row.bundle.error, isNull);
    expect(row.bundle.source, isNull);
  });

  test('cache keeps identity, encoded size and original expiry of a confirmed projection', () {
    var now = DateTime.utc(2026);
    const ttl = Duration(minutes: 1);
    final cache = ReadListCache(now: () => now, ttl: ttl);
    addTearDown(cache.close);

    final identity = ReadListIdentity.of(['signed-in']);
    final key = readListKey(identity, ReadListKind.plugins);
    final other = readListKey(ReadListIdentity.of(['signed-out']), ReadListKind.plugins);
    final source = [const PluginBundle(name: 'example', description: '插件', installed: true)];
    final projection = CachedPlugins(source);

    expect(cache.put(key, source, () => projection), isFalse);
    cache.stamp(source, identity, Object());
    expect(cache.put(other, source, () => projection), isFalse);
    expect(cache.put(key, source, () => projection), isTrue);
    expect(cache.encodedBytes, utf8.encode(jsonEncode(projection.toJson())).length);
    expect(cache.get<CachedPlugins>(key), same(projection));
    expect(cache.get<CachedPlugins>(other), isNull);

    now = now.add(ttl);
    expect(cache.get<CachedPlugins>(key), isNull);
  });
}
