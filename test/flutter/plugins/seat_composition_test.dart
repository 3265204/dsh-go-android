import 'dart:convert';
import 'dart:io';

import 'package:dsh_app/plugins/seams/seat_identity.dart';
import 'package:dsh_app/plugins/seams/seat_labels.dart';
import 'package:dsh_app/plugins/seams/seat_models.dart';
import 'package:dsh_app/plugins/seams/seat_planner.dart';
import 'package:dsh_app/plugins/seams/seat_state.dart';
import 'package:dsh_app/plugins/seams/slot_catalog.dart';
import 'package:dsh_client/dsh_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('UI skill and app expose the pinned DSH slot catalog', () {
    final spec = jsonDecode(File('../../runtime/engine.json').readAsStringSync());
    final schema = jsonDecode(File('assets/skills/dsh-go-ui/schema.json').readAsStringSync());
    final slots = schema['x-dsh-go']['slots'];
    expect(slotCatalogRelease, spec['dshVersion']);
    expect(slots['release'], slotCatalogRelease);
    expect(slots['known'], orderedEquals(slotCatalog.keys));
    expect(slots['unseatable'], unorderedEquals(slotCatalog.values.where((s) => !s.seatable).map((s) => s.key)));
    for (final key in ['app-cast.overlay', 'plugins.item.control']) {
      final slot = slotCatalog[key]!;
      expect(slot.kind, SlotKind.keyed);
      expect(slot.scope, SlotScope.root);
      expect(slot.replacesShippedUi, isTrue);
      expect(slot.policy.islands, isEmpty);
    }
  });

  test('seat defaults cannot launch an island without app wiring', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(slotAdapterRegistryProvider).adapters, isEmpty);
    expect(container.read(islandBudgetProvider), isA<NoIslandBudget>());
    expect(container.read(seatRenderersProvider).island, isNull);
    expect(container.read(seatRenderersProvider).webLink, isNull);
  });

  test('Cordis identity and seat link metadata work without view adapters', () {
    const plugin = CordisPlugin(pluginId: 'weather', agentId: 'local-agent');
    const seat = SlotOccupant(slot: Slots.cordisView, package: 'weather', label: ' Weather ');
    expect(cordisSeatMatches(plugin, seat), isTrue);
    expect(cordisSeatMatches(plugin, const SlotOccupant(slot: Slots.cordisView, package: 'other')), isFalse);
    expect(seatEntryTitle(seat), 'Weather');
    expect(seatWebTarget(seat, sessionId: 'session-x').sessionId, 'session-x');
  });
}
