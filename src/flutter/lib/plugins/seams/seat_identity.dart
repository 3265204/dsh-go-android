import 'package:dsh_client/dsh_client.dart' show CordisPlugin;

import './seat_models.dart';

/// [plugin] is the one behind [o] (its plugin or one of its packages).
/// Keep bare IDs while requiring the dynamic owner and package key to agree.
bool cordisSeatMatches(CordisPlugin plugin, SlotOccupant o) =>
    plugin.pluginId == o.cell ||
    plugin.pluginId == o.package ||
    plugin.packages.any((p) => p.packageId == o.cell || p.packageId == o.package) ||
    (o.package == 'dyn/${plugin.pluginId}' &&
        plugin.packages.any((p) => o.cell == '${plugin.pluginId}.${p.packageId}'));
