import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/phone/access_state.dart';
import '../../state/phone/phone_state.dart';
import '../common/step_transition.dart';
import '../onboarding/onboarding_button.dart';
import '../onboarding/onboarding_scaffold.dart';
import '../phone/phone_disclosure_sheet.dart';
import '../phone/restricted_settings_guide.dart';
import '../theme/theme.dart';
import './access_text.dart';
import './access_widgets.dart';

// One item at a time: why in a line, one key to where it is turned on, a
// check when the person comes back with it on. First run walks everything
// the picked features need; 设置 › 系统权限 walks one item.

/// Coming back to the app reads everything again: an item that is on now
/// shows its check and moves along. A maker's switch can't be read, so after
/// the trip the person says 「设好了」 (shown as 「已去设置」, never as on).
class AccessWalk extends ConsumerStatefulWidget {
  const AccessWalk({
    super.key,
    required this.items,
    required this.onDone,
    this.skipped = const {},
    this.onSkip,
    this.leading,
    this.vendor,
    this.revisit = false,
    this.beforeReview,
    this.onReviewed,
    this.reviewed = const {},
    this.onBack,
    this.initialItem,
    this.waitForNext = false,
  });

  /// In walk order; ones already settled are passed over.
  final List<AccessItem> items;

  /// Skipped earlier (first run, before the app went away).
  final Set<AccessItem> skipped;
  final ValueChanged<AccessItem>? onSkip;

  /// Every item is settled or skipped.
  final VoidCallback onDone;

  /// Top-left key (back, when opened from settings).
  final Widget? leading;

  /// The phone's maker, for the names of its switches.
  final String? vendor;

  /// A maker's switch already visited is shown again (opened from its row)
  /// rather than passed over.
  final bool revisit;

  /// First run asks even for previously granted system permissions. A
  /// capability may need separate consent before the app can use that grant.
  final Future<bool> Function(AccessItem)? beforeReview;
  final ValueChanged<AccessItem>? onReviewed;
  final Set<AccessItem> reviewed;

  /// First run can revisit prior decisions without making another system request.
  final VoidCallback? onBack;
  final AccessItem? initialItem;
  final bool waitForNext;

  /// How long the check shows before the next item.
  static const doneHold = Duration(milliseconds: 700);

  @override
  ConsumerState<AccessWalk> createState() => _AccessWalkState();
}

class _AccessWalkState extends ConsumerState<AccessWalk> {
  late final AppLifecycleListener _lifecycle;
  late final Set<AccessItem> _skipped = {...widget.skipped};

  AccessItem? _current;
  bool _initial = true;
  final _history = <AccessItem>[];
  int _visit = 0;

  /// Sent out to a dialog or settings page, not back yet.
  bool _away = false;
  bool _asking = false;
  final _acceptedForReview = <AccessItem>{};
  bool get _reviewsEach => widget.beforeReview != null;

  /// Tried once, and how many times.
  final _tries = <AccessItem, int>{};

  /// Came on, or said to be set, during this walk.
  final _finishedItems = <AccessItem>{};

  /// The item that just came on, showing its check.
  AccessItem? _done;
  Timer? _doneTimer;
  bool _advanceOnRead = false;
  bool _finished = false;

  bool _appInfoVisited = false;

  AccessDriver get _driver => ref.read(accessDriverProvider);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_onResume()));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _advance();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _doneTimer?.cancel();
    super.dispose();
  }

  AccessState _stateOf(AccessItem item, AccessReadings r) => accessStateOf(item, r, ref.read(accessVisitedProvider));

  /// The next item that needs the person, or done.
  void _advance() {
    final snapshot = ref.read(accessReadingsProvider);
    if (snapshot.isLoading) {
      // The first frame retries in build. Remember a skip or an expired timer.
      _advanceOnRead = _current != null;
      return;
    }
    _advanceOnRead = false;
    final r = snapshot.value;
    if (r == null) return;
    bool open(AccessItem i) => switch (_stateOf(i, r)) {
      AccessState.on => _reviewsEach && !widget.reviewed.contains(i),
      AccessState.visited => widget.revisit || (_reviewsEach && !widget.reviewed.contains(i)),
      AccessState.unreadable || AccessState.off || AccessState.unknown => true,
    };
    final first = _initial;
    _initial = false;
    final initial = first ? widget.initialItem : null;
    final remaining = widget.items.skip(_current == null ? 0 : widget.items.indexOf(_current!) + 1);
    final next =
        initial ?? remaining.where((i) => !_skipped.contains(i) && !_finishedItems.contains(i) && open(i)).firstOrNull;
    if (next == null) {
      if (_finished) return;
      _finished = true;
      widget.onDone();
      return;
    }
    if (next != _current) {
      if (_current case final last?) {
        _history.add(last);
      } else if (widget.onBack != null) {
        _history.addAll(widget.items.takeWhile((item) => item != next));
      }
      _show(next, revisiting: initial != null);
    }
  }

  void _show(AccessItem item, {bool revisiting = false}) {
    _doneTimer?.cancel();
    _advanceOnRead = false;
    final snapshot = ref.read(accessReadingsProvider);
    final reading = snapshot.isLoading ? null : snapshot.value;
    final alreadyReviewed =
        revisiting && widget.reviewed.contains(item) && reading != null && _stateOf(item, reading).settled;
    if (alreadyReviewed) _finishedItems.add(item);
    setState(() {
      _visit++;
      _away = false;
      _current = item;
      _done = alreadyReviewed ? item : null;
    });
  }

  void _previous() {
    if (_asking || _away) return;
    if (_history.isEmpty) {
      widget.onBack?.call();
    } else {
      _show(_history.removeLast(), revisiting: true);
    }
  }

  Widget _withBack(Widget page) => widget.onBack == null
      ? page
      : PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _previous();
          },
          child: page,
        );

  Future<void> _onResume() async {
    final visit = _visit;
    final item = _current;
    final wasAway = _away;
    final r = await ref.read(accessReadingsProvider.notifier).refresh();
    if (!mounted || visit != _visit) return;
    setState(() => _away = false);
    if (wasAway && item != null && _stateOf(item, r) == AccessState.on) _celebrate(item);
  }

  /// [item] is on: its check, then the next.
  void _celebrate(AccessItem item) {
    if (_done == item || (_reviewsEach && !_acceptedForReview.contains(item))) return;
    _finishedItems.add(item);
    widget.onReviewed?.call(item);
    setState(() => _done = item);
    _doneTimer?.cancel();
    if (widget.waitForNext) return;
    _doneTimer = Timer(
      AppMotion.of(context, AccessWalk.doneHold) == Duration.zero ? Duration.zero : AccessWalk.doneHold,
      () {
        if (mounted) _advance();
      },
    );
  }

  void _toast(String text) => ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _go(AccessItem item, {bool appInfo = false}) async {
    if (_away || _asking || _done != null || _current != item || ref.read(accessReadingsProvider).isLoading) return;
    if (widget.beforeReview case final review? when !_acceptedForReview.contains(item)) {
      setState(() => _asking = true);
      try {
        if (!await review(item) || !mounted || _current != item) return;
        _acceptedForReview.add(item);
      } finally {
        if (mounted) setState(() => _asking = false);
      }
    }
    final snapshot = ref.read(accessReadingsProvider);
    if (snapshot.isLoading) return;
    final currentReading = snapshot.value;
    if (_reviewsEach && currentReading != null && _stateOf(item, currentReading) == AccessState.on) {
      _celebrate(item);
      return;
    }
    if (item == AccessItem.accessibility && !ref.read(phoneProvider).disclosureAccepted) {
      // Opened from settings without 手机操控 ever turned on: its disclosure first.
      setState(() => _asking = true);
      try {
        if (!await showPhoneDisclosure(context, onboarding: widget.waitForNext) || !mounted) return;
        await ref.read(phoneProvider.notifier).acceptDisclosure();
        if (!mounted) return;
      } finally {
        if (mounted) setState(() => _asking = false);
      }
    }
    final priorTries = _tries[item] ?? 0;
    final visit = _visit;
    setState(() => _away = true);
    final opened = appInfo ? await _driver.openAppInfo() : await _driver.open(item, again: priorTries > 0);
    if (!mounted || visit != _visit) return;
    if (!opened) {
      setState(() => _away = false);
      final l10n = context.l10n;
      _toast(
        appInfo
            ? l10n.phoneOpenAppInfoFailed
            : item == AccessItem.accessibility
            ? l10n.phoneRestrictedOpenAccessibilityFailed
            : l10n.accessOpenFailed,
      );
      return;
    }
    setState(() {
      if (appInfo) {
        _appInfoVisited = true;
      } else {
        _tries[item] = priorTries + 1;
      }
    });
    // A system dialog answers when the call returns.
    if (item.opensDialog) await _onResume();
  }

  Future<void> _confirmVendor(AccessItem item) async {
    await ref.read(accessVisitedProvider.notifier).mark(item);
    if (mounted) _celebrate(item);
  }

  void _skip(AccessItem item) {
    if (_asking) return;
    _doneTimer?.cancel();
    _skipped.add(item);
    widget.onSkip?.call(item);
    _advance();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = DshColors.of(context);
    final snapshot = ref.watch(accessReadingsProvider);
    final readings = snapshot.value;
    ref.watch(accessVisitedProvider);
    // Readings that turn the item on (from the trip, or by any other way).
    ref.listen(accessReadingsProvider, (_, next) {
      if (next.isLoading) return;
      final r = next.value;
      final item = _current;
      if (r == null || item == null) return;
      final current = _stateOf(item, r);
      if (_done == item && !current.settled) {
        _doneTimer?.cancel();
        _finishedItems.remove(item);
        _advanceOnRead = false;
        setState(() => _done = null);
      }
      if (_advanceOnRead) {
        _advance();
      } else if (!_away && current == AccessState.on) {
        _celebrate(item);
      }
    });
    final item = _current;
    if (readings == null || item == null) {
      // The first readings came after the first frame: start now.
      if (!snapshot.isLoading && readings != null && !_finished) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _current == null) _advance();
        });
      }
      return _withBack(
        OnboardingScaffold(
          leading: widget.leading,
          children: [
            const Spacer(),
            Center(child: Text(l10n.accessWait)),
            const Spacer(),
          ],
        ),
      );
    }
    final state = _stateOf(item, readings);
    final done = _done == item || (!_reviewsEach && state == AccessState.on);
    final tries = _tries[item] ?? 0;
    final counter = widget.items.length > 1
        ? l10n.accessStepCount(widget.items.indexOf(item) + 1, widget.items.length)
        : null;
    // Android 13+ ROMs can report "clear" even when the switch is blocked.
    // Keep both destinations visible; only the suggested next action changes.
    final showGuide =
        item == AccessItem.accessibility && !done && state != AccessState.on && (readings.sdk ?? 33) >= 33;
    final suggestAppInfo =
        readings.restricted == RestrictedSettingsState.acknowledged ||
        (readings.restricted == null && readings.mayNeedRestricted && tries > 0 && !_appInfoVisited);

    // The line under the reason: what came of the last trip.
    final String? status;
    Color? statusColor;
    if (done) {
      status = item.vendor ? l10n.accessStateVisited : l10n.accessIsOn;
      statusColor = theme.colorScheme.primary;
    } else if (state == AccessState.on) {
      status = l10n.accessAlreadyOnReview;
    } else if (item.vendor && tries > 0) {
      status = l10n.accessDidYouSet;
    } else if (state == AccessState.unreadable) {
      status = l10n.accessReadFailed;
      statusColor = colors.warning;
    } else if (tries > 0 && !_away) {
      status = l10n.accessNotOnYet;
      statusColor = colors.warning;
    } else {
      status = null;
    }
    final path = item.path(l10n, vendor: widget.vendor ?? readings.vendor, app: readings.appLabel);

    final (String primary, VoidCallback onPrimary) = switch (item) {
      _ when _reviewsEach && state == AccessState.on => (l10n.accessUseExisting, () => unawaited(_go(item))),
      _ when item.vendor && tries > 0 => (l10n.accessItsSet, () => unawaited(_confirmVendor(item))),
      _ when item.vendor => (l10n.accessOpenSettings, () => unawaited(_go(item))),
      AccessItem.accessibility => (l10n.phoneRestrictedOpenAccessibility, () => unawaited(_go(item))),
      _ when tries > 0 => (l10n.commonRetry, () => unawaited(_go(item))),
      _ when item.opensDialog || item == AccessItem.battery => (l10n.accessGrantAction, () => unawaited(_go(item))),
      _ => (l10n.accessOpenSettings, () => unawaited(_go(item))),
    };
    final skip = (_reviewsEach ? l10n.accessSkipItem : l10n.accessSkip, () => _skip(item));
    final secondary = <(String, VoidCallback?)>[
      if (item.vendor && tries > 0)
        (l10n.accessOpenAgain, () => unawaited(_go(item)))
      else if (state == AccessState.unreadable || _away)
        (l10n.accessPoll, () => unawaited(_onResume())),
      skip,
    ];

    final guide = showGuide
        ? RestrictedSettingsGuide(
            key: const ValueKey('access-restricted'),
            inlineActions: false,
            rom: RomFamily.of(readings.manufacturer ?? readings.vendor ?? widget.vendor),
            suggestAppInfo: suggestAppInfo,
            onOpen: _away || _asking || snapshot.isLoading
                ? null
                : (destination) => unawaited(_go(item, appInfo: destination == RestrictedDestination.appInfo)),
          )
        : null;
    final textScaler = MediaQuery.textScalerOf(context);
    final page = OnboardingScaffold(
      key: ValueKey(item),
      leading: widget.leading,
      fillHeight: !showGuide,
      actions: guide == null
          ? AccessActions(
              primary: done && widget.waitForNext ? l10n.accessNextItem : primary,
              onPrimary: _away || _asking || snapshot.isLoading
                  ? null
                  : (done && widget.waitForNext ? _advance : onPrimary),
              secondary: done && widget.waitForNext ? const [] : secondary,
              hidden: done && !widget.waitForNext,
            )
          : OnboardingActions(
              primary: guide.action(context, primary: true),
              secondary: Row(
                children: [
                  Expanded(child: guide.action(context, primary: false)),
                  const SizedBox(width: 8),
                  Flexible(
                    child: TextButton(
                      onPressed: _asking ? null : skip.$2,
                      child: Text(skip.$1, textAlign: TextAlign.center),
                    ),
                  ),
                ],
              ),
            ),
      children: [
        if (!showGuide) const Spacer(),
        KeyedSubtree(
          key: ValueKey('access-step-${item.name}'),
          child: AccessHeader(
            icon: item.icon,
            title: item.title(l10n, vendor: widget.vendor ?? readings.vendor),
            message: item.why(l10n),
            counter: counter,
            done: done,
          ),
        ),
        if (path != null) ...[
          const SizedBox(height: 4),
          Text(
            l10n.accessWhere(path),
            key: const ValueKey('access-path'),
            style: theme.textTheme.bodySmall?.copyWith(color: colors.textTertiary),
          ),
        ],
        const SizedBox(height: 16),
        // The slot stays when there is nothing to say: no jump when there is.
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: textScaler.scale(14) * 1.5),
          child: status == null
              ? const SizedBox.shrink()
              : Text(status, style: theme.textTheme.bodyMedium?.copyWith(color: statusColor)),
        ),
        if (guide != null) ...[
          guide,
          if (state == AccessState.unreadable || _away)
            TextButton(onPressed: () => unawaited(_onResume()), child: Text(l10n.accessPoll)),
        ] else
          const Spacer(flex: 2),
      ],
    );
    return _withBack(AppStepTransition(step: item.index, child: page));
  }
}
