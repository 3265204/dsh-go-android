import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/account/update_state.dart';
import '../settings/settings_widgets.dart';
import '../theme/app_icons.dart';
import './update_sheet.dart';

/// 设置 → 关于: 「检查更新」 (marked when a new version is waiting) and the
/// daily automatic check switch. Plain rows, lined up with the [InfoRow]s.
class AppUpdateTiles extends ConsumerWidget {
  const AppUpdateTiles({super.key, this.tint});

  /// The group hue on the settings hub (rows get icons); null for plain rows.
  final int? tint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final update = ref.watch(appUpdateProvider);
    // No way to check at all; HarmonyOS checks, and its sheet only offers a page.
    if (!update.checkable) return const SizedBox.shrink();
    final controller = ref.read(appUpdateProvider.notifier);
    final tint = this.tint;
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SettingsTile(
          icon: tint == null ? null : AppIcons.checkUpdate,
          tint: tint ?? 0,
          spot: Spots.updateCheck,
          onTap: update.check == UpdateCheckPhase.checking ? null : () => unawaited(checkForUpdates(context, ref)),
          chevron: update.check != UpdateCheckPhase.checking),
        const SizedBox(height: 2),
        SettingsSwitchTile(
          icon: tint == null ? null : AppIcons.autoUpdate,
          tint: tint ?? 0,
          spot: Spots.updateAuto,
          subtitle: l10n.updateAutoCheckDaily,
          value: update.autoCheck,
          onChanged: (v) => unawaited(controller.setAutoCheck(v)),
        ),
      ],
    );
  }

}

/// The "new version" mark: a dot and a short label on a tinted pill.
/// 「新版本」: a small Material pill.
class UpdateBadge extends StatelessWidget {
  const UpdateBadge(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: ShapeDecoration(color: scheme.primaryContainer, shape: const StadiumBorder()),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onPrimaryContainer, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
