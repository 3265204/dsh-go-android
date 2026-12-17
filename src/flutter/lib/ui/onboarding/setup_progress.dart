import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../feel/feel.dart';
import '../../l10n/l10n.dart';
import '../../runtime/runtime_bridge.dart';
import '../../runtime/runtime_state.dart';
import '../../state/core/onboarding_state.dart';
import '../common/sliding_number.dart';
import '../theme/theme.dart';

/// The one way the app starts unpacking the runtime. A request while another
/// is on its way, or while Android is already unpacking, is that same request:
/// paging through first run, or coming back to it, never starts a second one
/// (the native `install_busy` check stays as the second line).
///
/// The state is whether the last request failed before Android reported
/// anything (a bridge that never got going); every other failure Android
/// reports itself, as `phase: error`.
class RuntimeInstallController extends Notifier<bool> {
  Future<void>? _pending;

  @override
  bool build() => false;

  /// [dropKept]: give up what a reset kept but cannot put back.
  Future<void> install({bool dropKept = false}) {
    if (_pending case final pending?) return pending;
    // Track progress even when the first-run wizard hasn't opened the ring.
    ref.read(installEtaProvider);
    if (ref.read(localRuntimeProvider).status.phase == RuntimePhase.installing) return Future.value();
    final run = _pending = _run(dropKept);
    return run.whenComplete(() {
      if (identical(_pending, run)) _pending = null;
    });
  }

  Future<void> _run(bool dropKept) async {
    state = false;
    // Installing means wanting it here: launches without it no longer skip setup.
    unawaited(ref.read(onboardingPrefsProvider.notifier).setLocalDeclined(false));
    try {
      final runtime = ref.read(localRuntimeProvider.notifier);
      await (dropKept ? runtime.installDroppingKept() : runtime.install());
    } catch (_) {
      if (ref.mounted && ref.read(localRuntimeProvider).status.phase == RuntimePhase.notInstalled) state = true;
    }
  }
}

final runtimeInstallProvider = NotifierProvider<RuntimeInstallController, bool>(RuntimeInstallController.new);

/// Where the runtime stands for first run.
enum SetupRuntime {
  /// Not there and not being unpacked (yet).
  absent,
  unpacking,

  /// Installed and current (the engine may be anywhere from stopped to running).
  ready,

  /// The unpack stopped: Android's error, or a request that never got going.
  failed,
}

SetupRuntime setupRuntimeOf(RuntimeStatus status, {bool launchFailed = false}) => switch (status.phase) {
  RuntimePhase.installing => SetupRuntime.unpacking,
  RuntimePhase.installed ||
  RuntimePhase.starting ||
  RuntimePhase.running ||
  RuntimePhase.stopping => SetupRuntime.ready,
  // An engine error with a current runtime is the engine's business, not setup's.
  RuntimePhase.error =>
    status.installedVersion != null && status.installedVersion == status.bundledVersion
        ? SetupRuntime.ready
        : SetupRuntime.failed,
  RuntimePhase.notInstalled => launchFailed ? SetupRuntime.failed : SetupRuntime.absent,
};

final setupRuntimeProvider = Provider<SetupRuntime>(
  (ref) => setupRuntimeOf(
    ref.watch(localRuntimeProvider.select((s) => s.status)),
    launchFailed: ref.watch(runtimeInstallProvider),
  ),
);

/// Rough time left for the unpack, from how fast it has gone since the first
/// progress report this provider saw; null until there is enough to go on.
/// One estimate for every place that shows the unpack, so they agree.
class InstallEtaController extends Notifier<Duration?> {
  DateTime? _t0;
  double _f0 = 0;

  @override
  Duration? build() {
    ref.listen(localRuntimeProvider.select((s) => s.progress), (_, next) => _track(next));
    // A new unpack (a retry) starts its own samples.
    ref.listen(localRuntimeProvider.select((s) => s.status.phase == RuntimePhase.installing), (was, now) {
      if (now && was == false) _reset();
    });
    return null;
  }

  void _reset() {
    _t0 = null;
    _f0 = 0;
    state = null;
  }

  void _track(RuntimeProgressEvent? progress) {
    if (progress == null) return;
    final now = DateTime.now();
    final f = progress.fraction;
    if (_t0 == null) {
      _t0 = now;
      _f0 = f;
      return;
    }
    final elapsed = now.difference(_t0!);
    final gained = f - _f0;
    if (gained < 0.04 || elapsed < const Duration(seconds: 3)) return;
    final perUnit = elapsed.inMilliseconds / gained;
    final next = Duration(milliseconds: (perUnit * (1 - f)).round());
    // Smooth the estimate so it doesn't jitter with each chunk.
    final eta = state;
    state = eta == null ? next : Duration(milliseconds: (eta.inMilliseconds * 0.6 + next.inMilliseconds * 0.4).round());
  }
}

final installEtaProvider = NotifierProvider<InstallEtaController, Duration?>(InstallEtaController.new);

/// 「48 / 120 MB，约 30 秒」: what is under the unpack's progress.
String? installMetaLine(L10n l10n, RuntimeProgressEvent? progress, Duration? eta) {
  if (progress == null) return null;
  String mb(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(0);
  final size = progress.total > 0 ? '${mb(progress.done)} / ${mb(progress.total)} MB' : null;
  final String? remaining;
  if (eta == null) {
    remaining = null;
  } else if (eta.inSeconds < 5) {
    remaining = l10n.shellRuntimeAlmostDone;
  } else if (eta.inSeconds < 60) {
    remaining = l10n.shellRuntimeSecondsRemaining((eta.inSeconds / 5).ceil() * 5);
  } else {
    remaining = l10n.shellRuntimeMinutesRemaining((eta.inSeconds / 60).ceil());
  }
  final line = [?size, ?remaining].join('，');
  return line.isEmpty ? null : line;
}

/// The runtime reached 100%.
void feelSetupReady() => Feel.finished(once: #setupReady);

// ── Pieces ───────────────────────────────────────────────────────────────────

/// The percentage inside a progress halo: display figures that roll as it
/// climbs, with a smaller `%`.
class SetupPercent extends StatelessWidget {
  const SetupPercent({super.key, required this.value, this.size = 40});

  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Already display-sized, inside a fixed ring: grows with the font only so far.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.5,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          SlidingNumber(
            // 0.29 × 100 is 28.999…: that is 29.
            (value * 100 + 1e-6).floor(),
            style: AppType.display(size: size, color: theme.colorScheme.onSurface),
          ),
          const SizedBox(width: 2),
          Text('%', style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// The middle of a setup halo: the percentage as the ring draws it ([value],
/// from [ProgressHalo.builder]); once [done] and the ring is full it stays at
/// 100 for [hold], while its digits land, then gives way to [check], felt and
/// heard ([feelSetupReady]). Already done when it comes up: the check at once,
/// quietly; under reduced motion: the check at once.
class SetupFigure extends StatefulWidget {
  const SetupFigure({super.key, required this.value, required this.done, required this.check, this.size = 40});

  final double value;
  final bool done;
  final Widget check;

  /// The figures' size ([SetupPercent.size]).
  final double size;

  static const hold = Duration(milliseconds: 400);

  @override
  State<SetupFigure> createState() => _SetupFigureState();
}

class _SetupFigureState extends State<SetupFigure> {
  late bool _landed = widget.done;
  Timer? _hold;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _settle();
  }

  @override
  void didUpdateWidget(SetupFigure oldWidget) {
    super.didUpdateWidget(oldWidget);
    _settle();
  }

  void _settle() {
    if (!widget.done) {
      _hold?.cancel();
      _hold = null;
      _landed = false;
      return;
    }
    if (_landed || widget.value < 1) return;
    // Reduced motion, even mid-hold: the check now, no timer left behind.
    if (AppMotion.reduced(context)) {
      _hold?.cancel();
      _hold = null;
      _landed = true;
      feelSetupReady();
      return;
    }
    _hold ??= Timer(SetupFigure.hold, () {
      if (!mounted) return;
      setState(() => _landed = true);
      feelSetupReady();
    });
  }

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppMotion.of(context, AppMotion.emphasized),
      switchInCurve: AppMotion.enter,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: Tween(begin: 0.85, end: 1.0).animate(animation), child: child),
      ),
      child: _landed
          ? KeyedSubtree(key: const ValueKey('check'), child: widget.check)
          : SetupPercent(key: const ValueKey('pct'), value: widget.value, size: widget.size),
    );
  }
}
