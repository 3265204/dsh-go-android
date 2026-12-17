import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/phone/access_state.dart';
import '../../state/core/android_features.dart';
import '../../state/phone/phone_state.dart';
import '../access/access_pick_page.dart';
import '../access/access_summary_page.dart';
import '../access/access_walk.dart';
import '../access/access_widgets.dart';
import '../access/phone_mode_sheet.dart';
import '../access/system_access_route.dart';
import '../common/risk_notice.dart';
import '../common/step_transition.dart';
import '../phone/dnd_mode_page.dart';
import '../phone/phone_disclosure_sheet.dart';
import '../theme/app_icons.dart';
import './onboarding_scaffold.dart';

// First run, step 3 of 4 on this phone, while the runtime unpacks: what DSH Go
// should do, then each permission it needs, one at a time, then where they all ended up.

/// Review permissions one at a time, then show a summary. Skipping the intro goes on
/// with nothing changed. The picks are kept until the step is over, so a
/// launch after the app was killed in system settings comes back to the walk.
class AccessStepPage extends ConsumerStatefulWidget {
  const AccessStepPage({super.key, required this.onDone, this.onBack, this.onSkip, this.startAtSummary = false});

  final VoidCallback onDone;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;
  final bool startAtSummary;

  @override
  ConsumerState<AccessStepPage> createState() => _AccessStepPageState();
}

class _AccessStepPageState extends ConsumerState<AccessStepPage> {
  late final AppLifecycleListener _lifecycle;
  late bool _summary = widget.startAtSummary;
  bool _intro = false;
  AccessItem? _initialItem;
  bool _walkedOnce = false;
  bool _finishing = false;
  // Null follows the saved checkpoint until Back or Continue takes over.
  bool? _showDnd;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_showDnd ?? ref.read(accessSetupProvider).pendingDnd) {
          ref.invalidate(phoneAccessibilityReadingProvider);
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _walked() {
    if (_walkedOnce) return;
    _walkedOnce = true;
    final readings = ref.read(accessReadingsProvider).value;
    // 系统操作 alone has no system permission to review.
    if (accessWalk(ref.read(accessSetupProvider).features ?? const {}, readings?.vendor).isEmpty) {
      unawaited(_finish());
      return;
    }
    setState(() => _summary = true);
  }

  /// 继续: what was picked goes on as the summary is left, so an item turned
  /// on from it counts ([AccessSetupController.finish]). If that fails (the
  /// readings could not be taken) the step is not over and nothing is lost:
  /// it says so with 重试 (over 继续 while it shows), and 继续 works again.
  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    if (ref.read(accessSetupProvider).features == null) {
      widget.onDone();
      return;
    }
    try {
      await ref.read(accessSetupProvider.notifier).finish();
    } catch (_) {
      _finishing = false;
      if (mounted) {
        final l10n = context.l10n;
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(l10n.accessFinishFailed),
              // Goes by itself: 继续 underneath does the same.
              persist: false,
              duration: const Duration(seconds: 6),
              action: SnackBarAction(label: l10n.commonRetry, onPressed: () => unawaited(_finish())),
            ),
          );
      }
      return;
    }
    if (!mounted) return;
    if (ref.read(accessSetupProvider).pendingDnd) {
      setState(() {
        _showDnd = true;
        _finishing = false;
      });
      return;
    }
    widget.onDone();
  }

  Future<void> _completeDnd() async {
    if (_finishing) return;
    _finishing = true;
    _showDnd = true;
    await ref.read(accessSetupProvider.notifier).clear();
    if (mounted) widget.onDone();
  }

  Future<void> _configureDnd() async {
    final a11y = ref.read(phoneAccessibilityReadingProvider).value ?? ref.read(phoneProvider).status.a11y;
    if (_finishing || !a11y.ok || !ref.read(accessDndDeviceReadyProvider)) return;
    _finishing = true;
    try {
      await Navigator.of(context)
          .push<void>(MaterialPageRoute(builder: (_) => const ScaffoldMessenger(child: PhoneDndPage(expandShizuku: true))));
    } finally {
      _finishing = false;
      if (mounted) ref.invalidate(phoneAccessibilityReadingProvider);
    }
  }

  Widget _dndPage() {
    final l10n = context.l10n;
    final (mode, connected) = ref.watch(
      phoneProvider.select((phone) {
        final bg = phone.status.background;
        return (bg.effectiveMode, bg.effectiveReady);
      }),
    );
    final fallback = ref.watch(phoneProvider.select((phone) => phone.status.a11y));
    final a11y = ref.watch(phoneAccessibilityReadingProvider).value ?? fallback;
    final repair = !a11y.ok;
    final available = ref.watch(accessDndDeviceReadyProvider) && !repair;
    final ready = available && mode != PhonePrivilegedMode.off && connected;
    return OnboardingScaffold(
      key: const ValueKey('access-step-dnd'),
      children: [
        const Spacer(),
        AccessHeader(
          icon: AppIcons.dndMode,
          title: l10n.phoneDndTitle,
          message: repair
              ? phoneAccessibilityRepairHint(l10n, a11y)
              : ready
              ? l10n.phoneDndChannelReady(mode.label(l10n))
              : available
              ? l10n.accessDndWhy
              : l10n.phoneNotReadyYet,
          done: ready,
        ),
        const Spacer(flex: 2),
        const SizedBox(height: 24),
        AccessActions(
          primary: repair
              ? l10n.phoneRestrictedOpenAccessibility
              : ready
              ? l10n.accessNextItem
              : available
              ? l10n.accessDndSetUp
              : l10n.commonRetry,
          onPrimary: repair
              ? () => unawaited(openPhoneAccessibilityRepair(context, ref, a11y))
              : ready
              ? _completeDnd
              : available
              ? _configureDnd
              : () {
                  ref.invalidate(phoneAccessibilityReadingProvider);
                  unawaited(ref.read(phoneProvider.notifier).refreshStatus());
                },
          secondary: ready ? const [] : [(l10n.accessSkipItem, _completeDnd)],
        ),
      ],
    );
  }

  Future<void> _skipReview() async {
    if (_finishing) return;
    _finishing = true;
    await ref.read(accessSetupProvider.notifier).clear();
    if (mounted) (widget.onSkip ?? widget.onDone)();
  }

  Future<bool> _authorizeUse(AccessItem item) async {
    final setup = ref.read(accessSetupProvider);
    if (setup.reviewed.contains(item)) return true;
    if (item == AccessItem.storage) {
      return confirmRisk(context, RiskNotices.phoneFilesFirstRun, onboarding: true);
    }
    if (item != AccessItem.accessibility) return true;
    final needsDisclosure = !ref.read(phoneProvider).disclosureAccepted;
    if (needsDisclosure && !await showPhoneDisclosure(context, onboarding: true)) return false;
    if (!mounted) return false;
    final mode = await showPhoneModeSheet(context);
    if (!mounted || mode == null) return false;
    if (needsDisclosure) {
      await ref.read(phoneProvider.notifier).acceptDisclosure();
      if (!mounted) return false;
    }
    final notifier = ref.read(accessSetupProvider.notifier);
    if (ref.read(accessSetupProvider).features == null) await notifier.startReview();
    await notifier.recordPhoneMode(mode);
    return mounted;
  }

  void _reviewed(AccessItem item) => unawaited(_saveReviewed(item));

  Future<void> _saveReviewed(AccessItem item) async {
    final notifier = ref.read(accessSetupProvider.notifier);
    if (ref.read(accessSetupProvider).features == null) await notifier.startReview();
    if (mounted) await notifier.markReviewed(item);
  }

  void _backToIntro() {
    setState(() {
      _walkedOnce = false;
      _initialItem = null;
      _intro = true;
    });
  }

  void _backFromSummary(List<AccessItem> items) {
    if (_finishing) return;
    final needsWalk = ref.read(accessSetupProvider).features == null;
    setState(() {
      _walkedOnce = false;
      _summary = false;
      _initialItem = items.lastOrNull;
      _intro = items.isEmpty;
    });
    if (needsWalk && items.isNotEmpty) unawaited(ref.read(accessSetupProvider.notifier).startReview());
  }

  Widget _withBack(Widget page, VoidCallback? back) => back == null
      ? page
      : PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) back();
          },
          child: page,
        );

  @override
  Widget build(BuildContext context) {
    final setup = ref.watch(accessSetupProvider);
    if (_showDnd ?? setup.pendingDnd) {
      return AppStepTransition(
        step: 3,
        child: _withBack(_dndPage(), () {
          if (_finishing) return;
          setState(() {
            _showDnd = false;
            _summary = true;
          });
        }),
      );
    }
    final readings = ref.watch(accessReadingsProvider).value;
    final os = ref.watch(operatingSystemProvider);
    final features = setup.features ?? (_summary ? accessFeaturesFor(os).toSet() : null);
    final Widget page;
    if (setup.loaded && (features == null || _intro)) {
      // Android starts with every supported item, not a pre-selected subset.
      final l10n = context.l10n;
      page = os == 'android'
          ? OnboardingScaffold(
              key: const ValueKey('review-intro'),
              children: [
                const Spacer(),
                OnboardingHeader(
                  icon: AppIcons.systemAccess,
                  title: l10n.accessPickTitle,
                  message: l10n.accessReviewIntro,
                ),
                const Spacer(flex: 2),
                const SizedBox(height: 24),
                AccessActions(
                  primary: l10n.accessReviewStart,
                  onPrimary: () {
                    if (setup.features == null) unawaited(ref.read(accessSetupProvider.notifier).startReview());
                    setState(() => _intro = false);
                  },
                  secondary: [(l10n.accessSkip, () => unawaited(_skipReview()))],
                ),
              ],
            )
          : AccessPickPage(
              key: const ValueKey('pick'),
              onPicked: (picked, phoneMode) {
                unawaited(ref.read(accessSetupProvider.notifier).choose(picked, phoneMode: phoneMode));
                setState(() => _intro = false);
              },
              onSkip: () => unawaited(_skipReview()),
            );
      return AppStepTransition(step: 0, child: _withBack(page, widget.onBack));
    } else if (features == null || readings == null || !setup.loaded) {
      page = OnboardingScaffold(
        key: const ValueKey('loading'),
        children: [
          const Spacer(),
          Center(child: Text(context.l10n.accessWait)),
          const Spacer(),
        ],
      );
      // Loading a saved item or summary is not a second navigation; the
      // parent may already be sliding this entire flow into view.
      return _withBack(page, widget.onBack);
    } else {
      final items = accessWalk(features, readings.vendor);
      final review = setup.reviewAll || (widget.startAtSummary && os == 'android');
      page = _summary
          ? AccessSummaryPage(
              key: const ValueKey('summary'),
              items: items,
              beforeReview: review ? _authorizeUse : null,
              onReviewed: review ? _reviewed : null,
              onDone: () => unawaited(_finish()),
            )
          : AccessWalk(
              key: const ValueKey('walk'),
              items: items,
              vendor: readings.vendor,
              skipped: setup.skipped,
              reviewed: setup.reviewed,
              onBack: _backToIntro,
              waitForNext: true,
              initialItem: _initialItem,
              beforeReview: review ? _authorizeUse : null,
              onReviewed: review ? _reviewed : null,
              onSkip: (item) => unawaited(ref.read(accessSetupProvider.notifier).skip(item)),
              onDone: _walked,
            );
      return AppStepTransition(
        step: _summary ? 2 : 1,
        child: _summary ? _withBack(page, () => _backFromSummary(items)) : page,
      );
    }
  }
}
