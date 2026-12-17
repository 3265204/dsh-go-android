import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n.dart';
import '../../../plugins/seams/seat_labels.dart';
import '../../../plugins/seams/seat_models.dart';
import '../../../plugins/seams/seat_planner.dart';
import '../../../plugins/seams/seat_state.dart';
import '../../../plugins/seams/slot_catalog.dart';
import '../../../state/plugins/plugins_state.dart';
import '../../common/empty_view.dart';
import '../../common/list_page_row.dart';
import '../../../state/engine_settings/schema_sections.dart' show namespaceTitle;
import '../../engine_settings/schema_form.dart' show SchemaUnsupportedField;
import '../../theme/app_icons.dart';
import '../../web/dsh_web_launcher.dart';
import '../../web/web_target.dart';
import './plugin_seat_page.dart';
import './seat_island.dart' show seatIslandLabels;

export '../../../plugins/seams/seat_labels.dart';

// The "open in DSH Web" end of the plugin seats (docs/design/plugin-seams.md
// §2): where an occupant lands in DSH Web, what it is called, and the entry a
// seat draws for it when it can't be a native form or an island in place.

/// Opens DSH Web on a target (in 网页模式 the web home itself goes there);
/// tests swap it for a recorder.
final seatWebOpenerProvider = Provider<void Function(BuildContext context, WidgetRef ref, DshWebTarget target)>(
  (ref) =>
      (context, ref, target) => openDshWeb(context, ref, target: target),
);

/// How a row leads into an occupant.
@immutable
class SeatRowEntry {
  const SeatRowEntry({required this.web, required this.open});

  /// It leaves for DSH Web (the row says 「网页版」).
  final bool web;
  final void Function(BuildContext context) open;
}

/// A row's way into [item] (from a [SeatPlacement.row] seat): the occupant's
/// own page when it can be a native form or an island at page size, DSH Web
/// otherwise. Call from a build: it watches the page's plan.
SeatRowEntry seatRowEntry(WidgetRef ref, SeatContext seat, SeatItem item, {required String title}) {
  final o = item.occupant;
  final page = SeatRequest(
    slot: o.slot,
    placement: SeatPlacement.page,
    sessionId: seat.sessionId,
    package: o.package,
    cell: o.cell,
  );
  final paged = ref
      .watch(seatPlanProvider(page))
      .visible
      .any((i) => i.mode == SeatMode.island || i.mode == SeatMode.native);
  if (paged) {
    return SeatRowEntry(
      web: false,
      open: (context) => Navigator.of(context).push(PluginSeatPage.route(title: title, request: page)),
    );
  }
  final bundle = seatBundleOf(ref.watch(installedPluginsProvider.select((s) => s.value)), o.package);
  final target = seatWebTarget(
    o,
    sessionId: seat.sessionId,
    bundle: bundle,
    labels: seatIslandLabels([item], ref.watch(bridgeInventoryProvider.select((s) => s.value))),
  );
  return SeatRowEntry(web: true, open: (context) => ref.read(seatWebOpenerProvider)(context, ref, target));
}

/// The seats' "open in DSH Web" entry (`SeatRenderers.webLink`).
///
/// - In a list ([SeatPlacement.row], [SeatPlacement.panel]): a row named for
///   the occupant, 「网页版」 at its end. When an island fits at page size the
///   row opens that page instead, and says nothing about the web.
/// - Filling a page: the occupant's name over 「在网页版打开」.
class SeatWebLink extends ConsumerWidget {
  const SeatWebLink({super.key, required this.seat, required this.item});

  final SeatContext seat;
  final SeatItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final o = item.occupant;
    final bundle = seatBundleOf(ref.watch(installedPluginsProvider.select((s) => s.value)), o.package);
    if (item.configNamespace case final ns?) {
      final title =
          bundle?.rows.where((row) => row.rowId == ns).firstOrNull?.meta?.title?.resolve() ?? namespaceTitle(ns);
      return SchemaUnsupportedField(title: title, ns: ns);
    }
    final name = seatEntryTitle(o, inventory: ref.watch(seatInventoryProvider), bundle: bundle);
    if (seat.placement == SeatPlacement.page || seat.placement == SeatPlacement.overlay) {
      final target = seatWebTarget(
        o,
        sessionId: seat.sessionId,
        bundle: bundle,
        labels: seatIslandLabels([item], ref.watch(bridgeInventoryProvider.select((s) => s.value))),
      );
      // Like the pages' empty states: centred, a little high.
      return Align(
        alignment: const Alignment(0, -0.5),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: EmptyView(
            icon: AppIcons.webApp,
            title: name,
            actionLabel: l10n.commonOpenInWeb,
            onAction: () => ref.read(seatWebOpenerProvider)(context, ref, target),
          ),
        ),
      );
    }
    final config = o.slot == Slots.bundleConfig || o.slot == Slots.rowConfig;
    final entry = seatRowEntry(ref, seat, item, title: config ? (bundle?.title() ?? name) : name);
    return ListPageRow(
      icon: config ? AppIcons.configure : AppIcons.plugin,
      title: config ? seatConfigTitle(o, bundle: bundle) : name,
      meta: entry.web ? l10n.commonWeb : null,
      chevron: true,
      onTap: () => entry.open(context),
    );
  }
}
