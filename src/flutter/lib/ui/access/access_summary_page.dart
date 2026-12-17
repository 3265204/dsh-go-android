import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/phone/access_state.dart';
import '../onboarding/onboarding_button.dart';
import '../onboarding/onboarding_scaffold.dart';
import '../settings/settings_widgets.dart';
import '../theme/app_icons.dart';
import './access_text.dart';
import './access_widgets.dart';
import './system_access_route.dart';

// First run, after the walk: where each item ended up, a way back to any
// that is still off.

/// ```
///   ▣  还有 1 项没开
///      随时可在「设置 › 系统权限」补开
///   ╭──────────────────────────────────╮
///   │ ▢ 允许通知               未开启 › │
///   │ ▢ 允许后台高耗电          已去设置 › │
///   ╰──────────────────────────────────╯
///   (               继续               )
/// ```
class AccessSummaryPage extends ConsumerWidget {
  const AccessSummaryPage({super.key, required this.items, required this.onDone, this.beforeReview, this.onReviewed});

  /// What the picked features need, in walk order.
  final List<AccessItem> items;

  final VoidCallback onDone;
  final Future<bool> Function(AccessItem)? beforeReview;
  final ValueChanged<AccessItem>? onReviewed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final readings = ref.watch(accessReadingsProvider).value ?? const AccessReadings();
    final visited = ref.watch(accessVisitedProvider);
    final setup = ref.watch(accessSetupProvider);
    bool skippedForAgent(AccessItem item) =>
        (item == AccessItem.storage || item == AccessItem.accessibility) && !setup.permits(item);
    final rows = [for (final item in items) (item, accessStateOf(item, readings, visited))];
    final left = rows.where((r) => !r.$2.settled || skippedForAgent(r.$1)).length;
    void open(AccessItem item) => openAccessItem(context, item, beforeReview: beforeReview, onReviewed: onReviewed);
    return OnboardingScaffold(
      children: [
        const Spacer(),
        OnboardingHeader(
          icon: left == 0 ? AppIcons.completed : AppIcons.systemAccess,
          title: left == 0 ? l10n.accessSummaryAllSet : l10n.accessSummaryLeft(left),
          message: l10n.accessSummaryMessage,
        ),
        const SizedBox(height: 28),
        SettingsSection(
          key: const ValueKey('access-summary-card'),
          margin: EdgeInsets.zero,
          footer: null,
          children: [
            for (final (item, state) in rows)
              if (state == AccessState.on && skippedForAgent(item))
                SettingsTile(
                  key: ValueKey('access-item-${item.name}'),
                  icon: item.icon,
                  tinted: false,
                  title: item.title(l10n, vendor: readings.vendor),
                  subtitle: l10n.accessOnNotUsed,
                  onTap: () => open(item),
                )
              else
                AccessItemTile(item: item, state: state, vendor: readings.vendor, onTap: () => open(item)),
          ],
        ),
        const Spacer(flex: 2),
        const SizedBox(height: 24),
        onboardingButton(key: const ValueKey('access-summary-done'), label: l10n.commonContinue, onPressed: onDone),
      ],
    );
  }
}
