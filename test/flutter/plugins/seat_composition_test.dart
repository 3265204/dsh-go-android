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
