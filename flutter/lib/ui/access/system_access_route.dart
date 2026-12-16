import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/phone/access_state.dart';
import '../shell/page_frame.dart';
import '../theme/app_icons.dart';
import './access_walk.dart';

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
