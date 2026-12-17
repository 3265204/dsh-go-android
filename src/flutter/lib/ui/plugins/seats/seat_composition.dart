import '../../../plugins/seams/adapters/cordis_adapter.dart';
import '../../../plugins/seams/adapters/dsh_ui_panel_adapter.dart';
import '../../../plugins/seams/adapters/schema_config_adapter.dart';
import '../../../plugins/seams/seat_planner.dart';
import '../../../plugins/seams/seat_state.dart';
import '../islands/island_host.dart' show liveIslandBudgetProvider;
import './seat_island.dart';
import './seat_links.dart';

/// Connects pure plans to app widgets and the existing gated island budget.
final appSeatOverrides = [
  slotAdapterRegistryProvider.overrideWith(
    (ref) => SlotAdapterRegistry(const [SchemaConfigAdapter(), CordisAdapter(), DshUiPanelAdapter()]),
  ),
  islandBudgetProvider.overrideWith((ref) => ref.watch(liveIslandBudgetProvider)),
  seatRenderersProvider.overrideWith(
    (ref) => SeatRenderers(
      island: (context, spec, items, fallback) => SeatIslandView(spec: spec, items: items, fallback: fallback),
      webLink: (context, seat, item) => SeatWebLink(seat: seat, item: item),
    ),
  ),
];
