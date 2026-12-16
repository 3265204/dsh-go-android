import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/phone/access_state.dart';
import '../../state/phone/phone_state.dart';
import '../common/brief_notice.dart';
import '../shell/page_frame.dart';
import '../theme/app_icons.dart';
import './access_walk.dart';

/// The OS grant and the service connection are independent of the Shizuku
/// transport. Older hosts can fall back to their last phone status snapshot.
final phoneAccessibilityReadingProvider = FutureProvider.autoDispose<PhoneA11yStatus?>((ref) {
  ref.watch(
    phoneProvider.select((phone) {
      final status = phone.status;
      return (status.a11y.enabled, status.a11y.serviceConnected, status.background.shizuku.running);
    }),
  );
  return ref.watch(phoneChannelProvider).readAccessibilityStatus();
});

String phoneAccessibilityRepairHint(L10n l10n, PhoneA11yStatus status) =>
    status.enabled ? l10n.phoneA11yRepairReconnect : l10n.phoneA11yRepairEnable;

/// The user makes the change in system Settings; never toggle the grant here.
Future<void> openPhoneAccessibilityRepair(BuildContext context, WidgetRef ref, PhoneA11yStatus status) async {
  if (!status.enabled) {
    await openAccessItem(context, AccessItem.accessibility);
  } else if (!await ref.read(phoneProvider.notifier).openAccessibilitySettings() && context.mounted) {
    showBriefNotice(context, context.l10n.phoneRestrictedOpenAccessibilityFailed);
  }
  if (context.mounted) ref.invalidate(phoneAccessibilityReadingProvider);
}

// One item's step on its own page: from 设置 › 系统权限 and from first run's
// summary, the same step first run walks.

/// Phone control and repair notifications can open outside the permission
/// list. Its cached reading may predate the service being turned on or off.
Future<void> openAccessibilityGuide(BuildContext context, WidgetRef ref) async {
  final readings = ref.exists(accessReadingsProvider)
      ? await ref.read(accessReadingsProvider.notifier).refresh()
      : await ref.read(accessReadingsProvider.future);
  if (!context.mounted || readings.accessibility == true) return;
  await openAccessItem(context, AccessItem.accessibility);
}

/// Pushes [item]'s step; it closes itself once the item is on (or 设好了,
/// or 跳过), and back closes it any time.
Future<void> openAccessItem(
  BuildContext context,
  AccessItem item, {
  Future<bool> Function(AccessItem)? beforeReview,
  ValueChanged<AccessItem>? onReviewed,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => AccessItemPage(item: item, beforeReview: beforeReview, onReviewed: onReviewed),
  ),
);

class AccessItemPage extends ConsumerWidget {
  const AccessItemPage({super.key, required this.item, this.beforeReview, this.onReviewed});

  final AccessItem item;
  final Future<bool> Function(AccessItem)? beforeReview;
  final ValueChanged<AccessItem>? onReviewed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navigator = Navigator.of(context);
    return AccessWalk(
      items: [item],
      revisit: true,
      beforeReview: beforeReview,
      onReviewed: onReviewed,
      waitForNext: beforeReview != null,
      leading: DshIconButton(
        icon: AppIcons.back,
        tooltip: context.l10n.commonBack,
        onPressed: () => navigator.maybePop(),
      ),
      onDone: () {
        if (navigator.canPop()) navigator.pop();
      },
    );
  }
}
