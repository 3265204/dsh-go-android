import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../phone/phone_channel.dart';
import '../../l10n/l10n.dart';
import '../../runtime/runtime_bridge.dart';
import '../../runtime/runtime_state.dart';
import '../engine/connection_state.dart';
import '../engine/engine_control.dart';
import '../engine/hosts_state.dart';
export '../../phone/phone_channel.dart';

final phoneChannelProvider = Provider<PhoneChannel>((ref) => PhoneChannel());

/// What the phone-control page shows: native status, the app list, the log.
class PhoneState {
  const PhoneState({
    this.status = const PhoneStatus.notReady(),
    this.loaded = false,
    this.policies,
    this.log = const [],
    this.toggling = false,
    this.retryingCleanup = const {},
    this.disclosureAccepted = false,
  });

  final PhoneStatus status;

  /// False until the first `status` reply (ready or not).
  final bool loaded;

  /// Null until read, or when the native side doesn't answer.
  final PhonePolicies? policies;

  /// Newest first.
  final List<PhoneLogEntry> log;

  /// The master switch is being flipped.
  final bool toggling;

  /// Physical task IDs awaiting a reply to a local cleanup retry.
  final Set<int> retryingCleanup;

  /// The 显著披露 was accepted once (persisted).
  final bool disclosureAccepted;

  PhoneState copyWith({
    PhoneStatus? status,
    bool? loaded,
    PhonePolicies? policies,
    List<PhoneLogEntry>? log,
    bool? toggling,
    Set<int>? retryingCleanup,
    bool? disclosureAccepted,
  }) => PhoneState(
    status: status ?? this.status,
    loaded: loaded ?? this.loaded,
    policies: policies ?? this.policies,
    log: log ?? this.log,
    toggling: toggling ?? this.toggling,
    retryingCleanup: retryingCleanup ?? this.retryingCleanup,
    disclosureAccepted: disclosureAccepted ?? this.disclosureAccepted,
  );
}

/// Outcome of flipping the master switch.
class PhoneToggleResult {
  const PhoneToggleResult({required this.ok, this.restarting = false});

  final bool ok;

  /// The local engine is restarting so the plugin mounts or unmounts.
  final bool restarting;
}

enum _PolicySwitch {
  ocr,
  dismiss,
  pause;

  bool? read(PhonePolicies? policies) => switch (this) {
    ocr => policies?.localOcrEnabled,
    dismiss => policies?.autoDismissEnabled,
    pause => policies?.pauseBackgroundOnScreenOffReading,
  };

  PhonePolicies apply(PhonePolicies policies, bool? value) => switch (this) {
    ocr => policies.withLocalOcrEnabled(value),
    dismiss => policies.withAutoDismissEnabled(value),
    pause => policies.withPauseBackgroundOnScreenOff(value),
  };
}

class PhoneController extends Notifier<PhoneState> {
  static const disclosureKey = 'phone_disclosure_v1';
  static const routineDisclosureKey = 'phone_disclosure_routine_v2';

  static const confirmPendingKey = 'phone_confirm_pending';

  StreamSubscription<PhoneStatus>? _sub;
  int? _statusRevision;
  int _policyRefresh = 0;
  int _appliedRefresh = 0;
  final _switchRevision = {for (final field in _PolicySwitch.values) field: 0};
  bool _routineDisclosureAccepted = false;

  PhoneChannel get _channel => ref.read(phoneChannelProvider);

  @override
  PhoneState build() {
    ref.onDispose(() => _sub?.cancel());
    unawaited(_loadDisclosure());
    unawaited(refresh());
    return const PhoneState();
  }

  Future<void> _loadDisclosure() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted) return;
      if (prefs.containsKey(confirmPendingKey)) await prefs.remove(confirmPendingKey);
      if (!ref.mounted) return;
      _routineDisclosureAccepted |= prefs.getBool(routineDisclosureKey) == true;
      if (_routineDisclosureAccepted || prefs.getBool(disclosureKey) == true) {
        state = state.copyWith(disclosureAccepted: true);
      }
    } catch (_) {
      // No preferences backend: ask again next time, which is the safe side.
    }
  }

  /// Status, app list and recent log, all at once.
  Future<bool> refresh() async {
    final ready = await refreshStatus();
    if (!ref.mounted || !ready) return false;
    await Future.wait([refreshPolicies(), refreshLog()]);
    return ready;
  }

  /// A stalled read can be retried without replaying the write. Dispose cancels its timer.
  Future<T> _boundedRead<T>(Future<T> call, T unavailable) async {
    final expired = Completer<T>();
    void expire() {
      if (!expired.isCompleted) expired.complete(unavailable);
    }

    final timer = Timer(const Duration(seconds: 5), expire);
    final remove = ref.onDispose(() {
      timer.cancel();
      expire();
    });
    try {
      return await Future.any([call, expired.future]);
    } finally {
      timer.cancel();
      remove();
    }
  }

  /// True only when this read supplies an accepted, ready native snapshot.
  Future<bool> refreshStatus() async {
    final revisionAtRequest = _statusRevision;
    final status = await _boundedRead(_channel.status(), const PhoneStatus.notReady());
    if (!ref.mounted) return false;
    if (!status.ready) {
      if (_statusRevision != revisionAtRequest) return false;
      if (_statusRevision != null) {
        // A transport failure is not evidence that the last task ended.
        state = state.copyWith(status: state.status.copyWith(ready: false, error: status.error), loaded: true);
      } else {
        _apply(status);
      }
      return false;
    }
    final accepted = _apply(status);
    if (accepted) {
      // Only now: activating the event stream with no native side reports an error.
      _sub ??= _channel.statusChanges.listen(_apply, onError: (_) {});
    }
    return accepted;
  }

  bool _apply(PhoneStatus status) {
    if (!ref.mounted) return false;
    final revision = status.statusRevision;
    if (status.statusRevisionPresent && revision == null) return false;
    final previous = _statusRevision;
    if (previous != null && (revision == null || revision <= previous)) return false;
    if (state.status.background.privileged != null && status.background.privileged == null) {
      // Losing a negotiated mode field cannot confirm that a channel is off.
      state = state.copyWith(status: state.status.copyWith(ready: false), loaded: true);
      return false;
    }
    if (revision != null) _statusRevision = revision;
    final taskEnded = state.status.task.active && !status.task.active;
    state = state.copyWith(status: status, loaded: true);
    if (taskEnded) unawaited(refreshLog());
    return true;
  }

  Future<void> refreshPolicies() async {
    final r = ref;
    final request = ++_policyRefresh;
    final revisions = Map.of(_switchRevision);
    final snapshot = await _boundedRead(_channel.getPolicies(), null);
    if (!r.mounted || request != _policyRefresh) return;
    final current = state.policies;
    final available = snapshot ?? current;
    if (available == null) return;
    var policies = available;
    // A later write or readback owns its field. A failed refresh leaves other switches unknown.
    for (final field in _PolicySwitch.values) {
      if (revisions[field] != _switchRevision[field]) {
        policies = field.apply(policies, field.read(current));
      } else if (snapshot == null) {
        policies = field.apply(policies, null);
      }
    }
    _appliedRefresh = request;
    state = state.copyWith(policies: policies);
  }

  Future<void> refreshLog({int limit = 50}) async {
    final log = await _channel.actionLog(limit: limit);
    if (!ref.mounted) return;
    final sorted = [...log];
    if (sorted.every((e) => e.time != null)) {
      sorted.sort((a, b) => b.time!.compareTo(a.time!));
    }
    state = state.copyWith(log: List.unmodifiable(sorted));
  }

  Future<void> acceptDisclosure() async {
    if (state.disclosureAccepted) return;
    _routineDisclosureAccepted = true;
    state = state.copyWith(disclosureAccepted: true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(routineDisclosureKey, true);
    } catch (_) {}
  }

  /// Flips 「手机操控」, then restarts a running local engine so the phone plugin
  /// mounts or unmounts (tools are fixed per DSH launch). In safe mode nothing
  /// loads plugins anyway: turning on is refused, turning off needs no restart.
  Future<PhoneToggleResult> setEnabled(bool enabled) async {
    if (state.toggling) return const PhoneToggleResult(ok: false);
    final runtime = ref.read(localRuntimeProvider).status;
    if (enabled && (runtime.inSafeMode || !state.disclosureAccepted)) {
      return const PhoneToggleResult(ok: false);
    }
    state = state.copyWith(toggling: true);
    var restarting = false;
    try {
      final ok = await _channel.setEnabled(enabled);
      if (!ok || !ref.mounted) return PhoneToggleResult(ok: ok);
      state = state.copyWith(status: state.status.copyWith(enabled: enabled));
      final now = ref.read(localRuntimeProvider).status;
      if (!now.inSafeMode && (now.phase == RuntimePhase.running || now.phase == RuntimePhase.starting)) {
        restarting = true;
        unawaited(EngineControl.restart(ref.container));
      }
      unawaited(refreshStatus());
      return PhoneToggleResult(ok: true, restarting: restarting);
    } finally {
      if (ref.mounted) state = state.copyWith(toggling: false);
    }
  }

  Future<bool> openAccessibilitySettings() => _channel.openAccessibilitySettings();

  Future<PhoneResult> grantSecureSettings() => _thenRefresh(_channel.grantSecureSettings());

  Future<bool> openAppDetails() => _channel.openAppDetails();

  Future<ScreenTestResult> testScreen() => _channel.testScreen();

  Future<bool> stopTask({int? taskId}) async {
    final id = taskId ?? (state.status.taskProtocol == 1 ? state.status.task.id : null);
    if (state.status.taskProtocol == 1 && id == null) return false;
    final ok = await _channel.stopTask(taskId: id);
    unawaited(refreshStatus());
    return ok;
  }

  /// Null when the original click for this physical task is still awaiting its reply.
  Future<bool?> retryTaskCleanup(int taskId) async {
    if (state.retryingCleanup.contains(taskId)) return null;
    state = state.copyWith(retryingCleanup: {...state.retryingCleanup, taskId});
    try {
      return await _channel.retryTaskCleanup(taskId);
    } finally {
      if (ref.mounted) {
        state = state.copyWith(retryingCleanup: {...state.retryingCleanup}..remove(taskId));
        unawaited(refreshStatus());
      }
    }
  }

  Future<bool> acknowledgeTaskInterruption(String batchToken) async {
    final ok = await _channel.acknowledgeTaskInterruption(batchToken);
    await refreshStatus();
    return ok;
  }

  Future<bool> retryTaskInterruptionStorage() async {
    final ok = await _channel.retryTaskInterruptionStorage();
    await refreshStatus();
    return ok;
  }

  Future<bool> resumeTask(int taskId) async {
    final ok = await _channel.resumeTask(taskId);
    unawaited(refreshStatus());
    return ok;
  }

  Future<bool> unrestrictTask(int taskId) => _thenRefresh(_channel.unrestrictTask(taskId));

  Future<bool> pauseTask(int taskId, bool paused) async {
    final ok = await _channel.pauseTask(taskId, paused);
    unawaited(refreshStatus());
    return ok;
  }

  Future<PhoneResult> setBackgroundMode(PhoneBackgroundMode mode) => _thenRefresh(_channel.setBackgroundMode(mode));

  Future<PhoneResult> setBackgroundViewport(PhoneBackgroundViewport preset) =>
      _changeBackground(_channel.setBackgroundViewport(preset), (bg) => bg.viewport == preset);

  Future<PhoneResult> setBackgroundParallelLimit(int limit) =>
      _changeBackground(_channel.setBackgroundParallelLimit(limit), (bg) => bg.parallelism?.configuredLimit == limit);

  Future<bool> setBackgroundPreview(bool enabled) async {
    final result = await _changeBackground(
      _channel.setBackgroundPreview(enabled).then((ok) => PhoneResult(ok)),
      (bg) => bg.previewVersion == 1 && bg.previewEnabled == enabled,
    );
    return result.ok;
  }

  /// Refused before any channel call when the native side doesn't offer [mode].
  Future<PhoneResult> setPrivilegedMode(PhonePrivilegedMode mode) => _ifSupported(
    mode,
    () => _channel.setPrivilegedMode(mode),
    (bg) => bg.effectiveMode == mode && (mode == PhonePrivilegedMode.off || bg.effectiveReady),
  );

  /// Only an explicit keep choice; rebuilding or refreshing never writes it.
  Future<PhoneResult> setBackgroundKeep(PhonePrivilegedMode mode, bool enabled) => _ifSupported(
    mode,
    () => _channel.setBackgroundKeep(mode, enabled),
    (bg) => bg.effectiveMode == mode && bg.privileged?.keep?.enabled == enabled && (!enabled || bg.keep.mode == mode),
  );

  /// Only an explicit tap: refresh, build and status events never prepare root.
  Future<PhoneResult> prepareRoot() =>
      _ifSupported(PhonePrivilegedMode.root, _channel.prepareRoot, (bg) => bg.root.connected);

  Future<PhoneResult> _ifSupported(
    PhonePrivilegedMode mode,
    Future<PhoneResult> Function() action,
    bool Function(PhoneBackgroundStatus) confirmed,
  ) => state.status.background.supportedModes.contains(mode)
      ? _changeBackground(action(), confirmed)
      : Future.value(PhoneResult(false, appL10n.phonePrivilegedUpgrade));

  /// Native may push a newer snapshot before the requested read returns.
  Future<PhoneResult> _changeBackground(
    Future<PhoneResult> call,
    bool Function(PhoneBackgroundStatus) confirmed,
  ) async {
    final r = ref;
    final result = await call;
    if (!r.mounted) return const PhoneResult(false);
    final previous = _statusRevision;
    final accepted = await refreshStatus();
    if (!r.mounted) return const PhoneResult(false);
    if (!result.ok) return result;
    if ((!accepted && _statusRevision == previous) || !state.status.ready || !confirmed(state.status.background)) {
      return const PhoneResult(false);
    }
    return result;
  }

  /// The old Shizuku choice asks whichever provider serves the shared API now, Sui included.
  Future<bool> requestPrivilegedPermission(PhonePrivilegedMode mode) {
    final background = state.status.background;
    if (mode != PhonePrivilegedMode.shizuku && mode != PhonePrivilegedMode.sui) return Future.value(false);
    if (!background.supportedModes.contains(mode)) return Future.value(false);
    final provider = mode == PhonePrivilegedMode.sui ? 'sui' : background.shizuku.provider;
    return provider == null ? requestShizukuPermission() : _thenRefresh(_channel.requestPrivilegedPermission(provider));
  }

  Future<bool> requestShizukuPermission() => _thenRefresh(_channel.requestShizukuPermission());

  Future<PhoneResult> adbStartPairing() => _thenRefresh(_channel.adbStartPairing());

  Future<PhoneResult> adbPair(String code, {int? port}) =>
      _changeBackground(_channel.adbPair(code, port: port), (bg) => bg.adb.paired);

  Future<PhoneResult> adbConnect({int? port}) =>
      _changeBackground(_channel.adbConnect(port: port), (bg) => bg.adb.connected);

  bool _writingRules = false;

  Future<bool> setRule(String package, AppRule rule, {String? label}) async {
    final current = state.policies;
    if (current == null || _writingRules) return false;
    _writingRules = true;
    try {
      final ok = await _channel.setAppRules(current.withRule(package, rule));
      if (!ok || !ref.mounted) return false;
      state = state.copyWith(policies: state.policies!.withRule(package, rule, label: label));
      return true;
    } finally {
      _writingRules = false;
    }
  }

  /// Old installs can disable or remove exemptions, not silently expand them.
  Future<bool> setAlwaysAllow({required bool enabled, required List<String> packages}) async {
    final current = state.policies;
    if (current == null || !current.alwaysAllowPackages.toSet().containsAll(packages)) return false;
    final ok = await _channel.setAlwaysAllow(enabled, packages);
    if (!ok || !ref.mounted) return false;
    state = state.copyWith(
      policies: state.policies!.withAlwaysAllow(enabled: enabled, packages: packages),
    );
    return true;
  }

  Future<bool> setLocalOcrEnabled(bool enabled) =>
      _writeSwitch(_PolicySwitch.ocr, enabled, _channel.setLocalOcrEnabled);

  Future<bool> setAutoDismissEnabled(bool enabled) =>
      _writeSwitch(_PolicySwitch.dismiss, enabled, _channel.setAutoDismissEnabled);

  Future<bool> setPauseBackgroundOnScreenOff(bool enabled) =>
      _writeSwitch(_PolicySwitch.pause, enabled, _channel.setPauseBackgroundOnScreenOff);

  Future<bool> _writeSwitch(_PolicySwitch field, bool enabled, Future<bool> Function(bool) write) async {
    if (field.read(state.policies) == null) return false;
    final r = ref;
    final request = _switchRevision[field] = _switchRevision[field]! + 1;
    final ok = await write(enabled);
    if (!r.mounted || request != _switchRevision[field]) return false;
    // Also retire full reads started while the write was still pending.
    final read = _switchRevision[field] = request + 1;
    final refresh = _policyRefresh;
    final snapshot = await _boundedRead(_channel.getPolicies(includeLabels: false), null);
    final value = field.read(snapshot);
    if (!r.mounted || read != _switchRevision[field]) return false;
    final current = state.policies;
    if (current != null && _appliedRefresh <= refresh) {
      state = state.copyWith(policies: field.apply(current, value));
    }
    return ok && value == enabled && field.read(state.policies) == enabled;
  }

  /// 解除限制: lifts or restores one hard rule. Lifting is refused while any
  /// task may act (read afresh; native refuses it too): the agent driving the
  /// phone must not widen its own reach. False when refused or the native side
  /// said no (nothing changes).
  Future<bool> setUnlock(PhoneUnlock unlock, bool on) async {
    if (state.policies == null) return false;
    if (on) {
      await refreshStatus();
      if (!ref.mounted || state.status.anyTaskBusy) return false;
    }
    final ok = await _channel.setUnlock(unlock, on);
    if (!ok || !ref.mounted) return false;
    final current = state.policies;
    if (current != null) state = state.copyWith(policies: current.withUnlock(unlock, on));
    return true;
  }

  Future<T> _thenRefresh<T>(Future<T> call) async {
    final result = await call;
    if (ref.mounted) unawaited(refreshStatus());
    return result;
  }
}

final phoneProvider = NotifierProvider<PhoneController, PhoneState>(PhoneController.new);

const _phoneSettingsObservingChannel = MethodChannel('dsh/phone/settings_observing');

/// Reference-counted Android polling lease held only while a phone settings screen
/// is mounted, so [phoneStopWatcherProvider]'s permanent event sink does not keep
/// 2 s foreground status polling running on unrelated screens.
final phoneSettingsObservingProvider = Provider.autoDispose<void>((ref) {
  Future<void> setObserving(bool observing) async {
    try {
      await _phoneSettingsObservingChannel.invokeMethod<void>('setSettingsObserving', {'observing': observing});
    } on MissingPluginException {
      // Older native host or test environment without this lease channel.
    } on PlatformException {
      // Best-effort polling hint; push events and manual refresh still work.
    }
  }

  unawaited(setObserving(true));
  ref.onDispose(() => unawaited(setObserving(false)));
});

/// Why phone control can't work right now; null when nothing stands in the way.
enum PhoneBlocker {
  /// The native module didn't answer: 未就绪.
  notReady,

  /// The local engine runs (or will start) the rescue profile, which loads no plugins.
  safeMode,

  /// The chat is on a remote host; phone tools exist only in the local engine.
  remoteHost,
}

final phoneBlockerProvider = Provider<PhoneBlocker?>((ref) {
  final phone = ref.watch(phoneProvider.select((s) => (s.loaded, s.status.ready)));
  if (phone.$1 && !phone.$2) return PhoneBlocker.notReady;
  if (ref.watch(localRuntimeProvider.select((s) => s.status.inSafeMode))) {
    return PhoneBlocker.safeMode;
  }
  if (!ref.watch(activeHostProvider).isLocal) return PhoneBlocker.remoteHost;
  return null;
});

/// Legacy-only launches keep the original cancel-all watcher. Modern stops are
/// native and session-scoped; without an atomic host run-cancel protocol they
/// refuse further phone calls but do not claim to stop host reasoning. Mixed
/// launches never borrow legacy cancel-all to cancel another modern session.
final phoneStopWatcherProvider = Provider<void>((ref) {
  final channel = ref.watch(phoneChannelProvider);
  StreamSubscription<PhoneStatus>? sub;
  var disposed = false;
  int? statusRevision;
  bool acceptStatus(PhoneStatus status) {
    if (!status.ready) return false;
    final revision = status.statusRevision;
    if (status.statusRevisionPresent && revision == null) return false;
    final previous = statusRevision;
    if (previous != null && (revision == null || revision <= previous)) return false;
    if (revision != null) statusRevision = revision;
    return true;
  }

  ref.onDispose(() {
    disposed = true;
    unawaited(sub?.cancel());
  });
  unawaited(() async {
    final status = await channel.status();
    // No native side (tests, an older build): nothing to watch.
    if (disposed || !acceptStatus(status)) return;
    var userStopped = status.task.stopped && (status.task.stopSource == null || status.task.stopSource == 'USER');
    var active = status.task.active;
    var launch = status.callerCapability?.launch;
    // An existing task may identify its session before the full task list arrives.
    var modernSeen =
        status.callerCapability?.modernSeen == true ||
        status.task.ownerSessionId != null ||
        status.tasks.any((task) => task.sessionId != null);
    var versioned = status.taskProtocol == 1 || launch != null;
    sub = channel.statusChanges.listen((s) {
      if (disposed || !acceptStatus(s)) return;
      final capability = s.callerCapability;
      final previousLaunch = launch;
      if (capability != null && previousLaunch != null && capability.launch < previousLaunch) return;
      final modernTasks = s.task.ownerSessionId != null || s.tasks.any((task) => task.sessionId != null);
      if (capability != null && (previousLaunch == null || capability.launch > previousLaunch)) {
        launch = capability.launch;
        modernSeen = (previousLaunch == null && modernSeen) || capability.modernSeen || modernTasks;
        versioned = true;
        userStopped = s.task.stopped && (s.task.stopSource == null || s.task.stopSource == 'USER');
        active = s.task.active;
        return; // A new launch is a baseline, not a stop edge.
      }
      modernSeen = modernSeen || capability?.modernSeen == true || modernTasks;
      versioned = versioned || s.taskProtocol == 1 || capability != null;
      // Session-aware native owns targeted stopping. The host API has no atomic
      // expected-run cancellation, so never cancel a later turn or every conversation.
      // Native also reports a stop when the screen goes off or the service leaves while no
      // phone task runs. That interrupted nothing, so it must not end the conversations
      // (1.0.14 lost native's own "only a running task stops" check: #848, #926, #968).
      // Newer native says so itself, decided as it stopped. Status pushes are re-sampled, not
      // queued, so the neighbouring snapshots can miss a task that just began or just ended;
      // they are only the fallback for a native that doesn't report it.
      final interrupted = s.task.interrupted ?? (active || s.task.active);
      // Ambient interruption stops phone work, not every conversation on the host.
      final userStop = s.task.stopped && (s.task.stopSource == null || s.task.stopSource == 'USER');
      if (userStop && !userStopped && interrupted && !modernSeen && (capability != null || !versioned)) {
        unawaited(_cancelLocalTurns(ref));
      }
      // A later ambient source in the same hold must not re-arm cancel-all.
      userStopped = s.task.stopped && (userStopped || userStop);
      active = s.task.active;
    }, onError: (_) {});
  }());
});

Future<void> _cancelLocalTurns(Ref ref) async {
  final client = ref.read(localConnectionProvider).value?.client;
  if (client == null) return;
  try {
    for (final s in await client.listSessions()) {
      if (s.running) {
        await client.cancel(s.sessionId).catchError((Object _) {});
      }
    }
  } catch (_) {
    // The engine may be restarting; nothing left to stop then.
  }
}
