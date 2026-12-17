import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../runtime/background_net.dart' show backgroundSettingsProvider;
import '../../runtime/runtime_bridge.dart' show RuntimePhase;
import '../../runtime/runtime_state.dart';

import '../core/android_features.dart';
import '../engine/engine_control.dart';
import '../account/notify_state.dart';
import './phone_state.dart';
import '../settings/settings_state.dart';
import './system_actions_state.dart';

// First run and Settings use the same feature-to-permission mapping and system channels.

/// What a person picks on first run: things DSH Go does, not permission names.
/// What [os] offers is [accessFeaturesFor]'s, never all of these.
enum AccessFeature { files, phone, background, calendar, alerts, systemActions }

/// What first run and 系统权限 offer on [os], in their order. HarmonyOS and iOS
/// have only what works there: their files and windows over other apps aren't
/// reachable, and nothing keeps a turn running in the background (后台运行 says
/// so), which leaves notifications their own feature. HarmonyOS reaches the
/// phone only through 系统操作, which needs no permission of its own.
List<AccessFeature> accessFeaturesFor(String os) => switch (os) {
  'ohos' => const [AccessFeature.alerts, AccessFeature.systemActions],
  _ when androidSystemFeaturesOn(os) => const [
    AccessFeature.files,
    AccessFeature.phone,
    AccessFeature.background,
    AccessFeature.calendar,
  ],
  _ => const [AccessFeature.alerts],
};

/// Native prompts first, followed by system and device-specific settings.
enum AccessItem {
  storage,
  notifications,
  battery,
  vendorBackground,
  autostart,
  accessibility,
  popup,
  calendar;

  /// A maker's own switch: no API reports it, so the person says it is set.
  bool get vendor => vendorWire != null;

  /// Its name for the native side (`VendorSettings.Switch`).
  String? get vendorWire => switch (this) {
    vendorBackground => 'background',
    autostart => 'autostart',
    popup => 'popup',
    _ => null,
  };

  /// Asked for on [os] with a system dialog: the answer is back when the call
  /// returns. HarmonyOS and iOS ask for notifications that way; Android's come
  /// with their channels, and this opens their settings page.
  bool dialogOn(String os) =>
      this == storage || this == calendar || (this == notifications && !androidSystemFeaturesOn(os));
}

/// Where an item stands.
enum AccessState {
  /// Detected on.
  on,

  /// Detected off.
  off,

  /// A maker's switch the person went to and says is set ([AccessItem.vendor]).
  visited,

  /// The system could not return a reading; never treat this as a grant.
  unreadable,

  /// A maker's switch not visited yet.
  unknown;

  /// Nothing left to do for it.
  bool get settled => this == on || this == visited;
}

/// The makers' own switches, by the native vendor key (`VendorSettings.kt`
/// holds their pages). Huawei and Honor keep start-up and background running
/// on one page; OPPO keeps everything on the app's details page; Samsung's
/// 「不受限制」 is the system's battery exemption.
const vendorSwitches = <String, List<AccessItem>>{
  'vivo': [AccessItem.vendorBackground, AccessItem.autostart, AccessItem.popup],
  'xiaomi': [AccessItem.vendorBackground, AccessItem.autostart, AccessItem.popup],
  'huawei': [AccessItem.vendorBackground],
  'honor': [AccessItem.vendorBackground],
  'oppo': [AccessItem.vendorBackground],
};

/// What [feature] needs on a phone of [vendor], in walk order.
List<AccessItem> accessItemsFor(AccessFeature feature, String? vendor) {
  final own = vendorSwitches[vendor] ?? const <AccessItem>[];
  final items = switch (feature) {
    AccessFeature.files => [AccessItem.storage],
    AccessFeature.phone => [AccessItem.accessibility, AccessItem.notifications, AccessItem.popup],
    AccessFeature.background => [
      AccessItem.notifications,
      AccessItem.battery,
      AccessItem.vendorBackground,
      AccessItem.autostart,
    ],
    AccessFeature.calendar => [AccessItem.calendar],
    AccessFeature.alerts => [AccessItem.notifications],
    AccessFeature.systemActions => <AccessItem>[],
  };
  return [
    for (final item in AccessItem.values)
      if (items.contains(item) && (!item.vendor || own.contains(item))) item,
  ];
}

/// Everything [features] need, each item once, in walk order.
List<AccessItem> accessWalk(Iterable<AccessFeature> features, String? vendor) {
  final wanted = {for (final f in features) ...accessItemsFor(f, vendor)};
  return [
    for (final item in AccessItem.values)
      if (wanted.contains(item)) item,
  ];
}

/// A null reading is unknown, not a reason to skip a selected permission.
class AccessReadings {
  const AccessReadings({
    this.vendor,
    this.appLabel,
    this.storage,
    this.notifications,
    this.battery,
    this.accessibility,
    this.calendar,
    this.restricted,
    this.sdk,
    this.manufacturer,
    this.sideloaded,
  });

  /// `vivo`, `xiaomi`, `huawei`, `honor`, `oppo`, `samsung`; null for the rest.
  final String? vendor;

  /// The app's name as system settings list it.
  final String? appLabel;
  final bool? storage;
  final bool? notifications;
  final bool? battery;
  final bool? accessibility;
  final bool? calendar;

  final RestrictedSettingsState? restricted;
  final int? sdk;
  final String? manufacturer;
  final bool? sideloaded;

  bool? granted(AccessItem item) => switch (item) {
    AccessItem.storage => storage,
    AccessItem.notifications => notifications,
    AccessItem.battery => battery,
    AccessItem.accessibility => accessibility,
    AccessItem.calendar => calendar,
    AccessItem.vendorBackground || AccessItem.autostart || AccessItem.popup => null,
  };

  /// Android's 「受限制的设置」 may stand in front of the accessibility switch.
  bool get mayNeedRestricted =>
      PhoneDevice(sdkInt: sdk, sideloaded: sideloaded, restricted: restricted).mayNeedRestrictedSettings;
}

/// Maker-specific switches require confirmation because Android cannot report them.
AccessState accessStateOf(AccessItem item, AccessReadings readings, Set<AccessItem> visited) {
  if (item.vendor) return visited.contains(item) ? AccessState.visited : AccessState.unknown;
  return switch (readings.granted(item)) {
    true => AccessState.on,
    false => AccessState.off,
    null => AccessState.unreadable,
  };
}

// ── Reading and opening ─────────────────────────────────────────────────────

/// Reads every item and opens where each is turned on.
abstract class AccessDriver {
  Future<AccessReadings> read();

  /// The system dialog for [item], else its settings page; [again] after a
  /// denial goes to the page a dialog can no longer be raised from. False
  /// when nothing opened.
  Future<bool> open(AccessItem item, {bool again = false});

  /// This app's system info page (「允许受限制的设置」).
  Future<bool> openAppInfo();
}

/// The real phone: the same channels the features use.
class SystemAccessDriver implements AccessDriver {
  SystemAccessDriver(this.ref);

  final Ref ref;

  static Future<T?> _safe<T>(Future<T?> Function() read) async {
    try {
      return await read();
    } catch (_) {
      // No native side (tests, desktop), or it failed: unknown.
      return null;
    }
  }

  Future<bool?> _readNotifications() => _safe(() async {
    final s = await ref.read(notifyChannelProvider).status();
    return s.native ? s.enabled : null;
  });

  @override
  Future<AccessReadings> read() async {
    // Only what [accessFeaturesFor] offers there: the runtime's storage and
    // battery answers on HarmonyOS and iOS aren't readings (always not granted,
    // an error) and the rest has no native side. Unread, none can show as off.
    if (!androidSystemFeaturesOn(ref.read(operatingSystemProvider))) {
      final notify = _readNotifications();
      final readings = AccessReadings(notifications: await notify);
      ref.invalidate(notifySystemStatusProvider);
      return readings;
    }
    final bridge = ref.read(runtimeBridgeProvider);
    final phone = ref.read(phoneProvider.notifier);
    final info = _safe(() => ref.read(backgroundSettingsProvider.future));
    final storage = _safe(() async => (await bridge.storageStatus()).granted);
    final notify = _readNotifications();
    final battery = _safe(bridge.batteryExempt);
    final calendar = _safe(bridge.calendarGranted);
    final accessibility = _safe(ref.read(phoneChannelProvider).readAccessibilityStatus);
    final phoneRead = _safe(() async {
      await phone.refreshStatus();
      return true;
    });
    final access = await accessibility;
    // After the first device snapshot, a slow Shizuku status call must not
    // hold up a fresh Android accessibility reading when returning from Settings.
    if (access == null || !ref.read(phoneProvider).loaded) await phoneRead;
    final status = ref.read(phoneProvider).status;
    final settings = await info;
    // Keep the pages that show the same facts in step.
    ref.invalidate(batteryExemptProvider);
    ref.invalidate(notifySystemStatusProvider);
    return AccessReadings(
      vendor: settings?.vendor,
      appLabel: settings?.label,
      storage: await storage,
      notifications: await notify,
      battery: await battery,
      calendar: await calendar,
      accessibility: access?.enabled ?? (status.ready ? status.a11y.enabled : null),
      restricted: status.device.restricted,
      sdk: status.device.sdkInt,
      manufacturer: status.device.manufacturer,
      sideloaded: status.device.sideloaded,
    );
  }

  @override
  Future<bool> open(AccessItem item, {bool again = false}) async {
    final bridge = ref.read(runtimeBridgeProvider);
    final opened = await _safe<bool>(() async {
      switch (item) {
        case AccessItem.storage:
          final access = await bridge.requestStorage();
          if (access.granted) return true;
          // The device ignores legacy storage: 「所有文件访问」 is the way.
          if (access.permission && !access.legacy) return bridge.openAllFilesAccess();
          // Denied again: the dialog won't come back, the app's page will.
          if (again) return ref.read(phoneProvider.notifier).openAppDetails();
          return true;
        case AccessItem.calendar:
          if (again) return ref.read(phoneProvider.notifier).openAppDetails();
          await bridge.requestCalendar();
          return true;
        case AccessItem.notifications:
          final notify = ref.read(notifyChannelProvider);
          if (again || androidSystemFeaturesOn(ref.read(operatingSystemProvider))) return notify.openSettings();
          // The system's dialog; refused, the step says so and 重试 comes back
          // here with [again], for the settings a dialog can no longer reach.
          await notify.requestPermission();
          return true;
        case AccessItem.battery:
          return await bridge.requestBatteryExempt() ?? false;
        case AccessItem.vendorBackground || AccessItem.autostart || AccessItem.popup:
          return await bridge.openVendorSettings(item.vendorWire!) != null;
        case AccessItem.accessibility:
          return ref.read(phoneProvider.notifier).openAccessibilitySettings();
      }
    });
    return opened ?? false;
  }

  @override
  Future<bool> openAppInfo() async => await _safe(ref.read(phoneProvider.notifier).openAppDetails) ?? false;
}

final accessDriverProvider = Provider<AccessDriver>((ref) => SystemAccessDriver(ref));

/// The latest readings; [AccessReadingsController.refresh] reads again (on
/// coming back from system settings).
final accessReadingsProvider = AsyncNotifierProvider<AccessReadingsController, AccessReadings>(
  AccessReadingsController.new,
);

class AccessReadingsController extends AsyncNotifier<AccessReadings> {
  @override
  Future<AccessReadings> build() => _read();

  Future<AccessReadings> _read() async {
    try {
      return await ref.read(accessDriverProvider).read();
    } catch (_) {
      // Leave the retry and skip actions available on a missing or failed bridge.
      return const AccessReadings();
    }
  }

  /// Reads again, keeping the last readings on screen meanwhile.
  Future<AccessReadings> refresh() async {
    final readings = await _read();
    if (ref.mounted) state = AsyncData(readings);
    return readings;
  }
}

/// The makers' switches the person went to and said are set: no API reports
/// them, so this is the only record (`system_access_visited`).
final accessVisitedProvider = NotifierProvider<AccessVisitedController, Set<AccessItem>>(AccessVisitedController.new);

class AccessVisitedController extends Notifier<Set<AccessItem>> {
  static const prefsKey = 'system_access_visited';

  @override
  Set<AccessItem> build() {
    unawaited(_load());
    return const {};
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final names = prefs.getStringList(prefsKey) ?? const [];
      if (!ref.mounted) return;
      state = {...state, for (final n in names) ?AccessItem.values.asNameMap()[n]};
    } catch (_) {}
  }

  Future<void> mark(AccessItem item) async {
    if (state.contains(item)) return;
    state = {...state, item};
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(prefsKey, [for (final i in state) i.name]);
    } catch (_) {}
  }
}

// ── First run ───────────────────────────────────────────────────────────────

/// First run's picks while it walks them (`onboarding_access`), so a launch
/// after the app was killed in system settings comes back to the same walk.
class AccessSetup {
  const AccessSetup({
    this.loaded = false,
    this.features,
    this.phoneMode,
    this.skipped = const {},
    this.reviewAll = false,
    this.reviewed = const {},
    this.pendingDnd = false,
  });

  final bool loaded;

  /// Picked, and being walked; null before the pick (or after a skip).
  final Set<AccessFeature>? features;

  final PhoneConfirmMode? phoneMode;

  /// Items passed over with 「跳过」.
  final Set<AccessItem> skipped;

  /// Reviewing all supported permissions does not opt into any Agent capability.
  final bool reviewAll;
  final Set<AccessItem> reviewed;

  /// The review has already been applied. Resuming should offer setup, never
  /// restore the settings route, request authorization or apply consent twice.
  final bool pendingDnd;

  bool permits(AccessItem item) => !reviewAll || reviewed.contains(item);
}

final accessDndDeviceReadyProvider = Provider.autoDispose<bool>((ref) {
  final phone = ref.watch(phoneProvider);
  final status = phone.status;
  return ref.watch(operatingSystemProvider) == 'android' &&
      phone.loaded &&
      phone.disclosureAccepted &&
      status.ready &&
      status.enabled &&
      status.background.androidOk &&
      status.background.supportedModes.contains(PhonePrivilegedMode.shizuku) &&
      ref.watch(phoneBlockerProvider) == null;
});

final accessSetupProvider = NotifierProvider<AccessSetupController, AccessSetup>(AccessSetupController.new);

class AccessSetupController extends Notifier<AccessSetup> {
  static const prefsKey = 'onboarding_access';

  Future<void>? _finishing;

  @override
  AccessSetup build() {
    unawaited(_load());
    return const AccessSetup();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(prefsKey);
      if (!ref.mounted) return;
      if (raw == null) {
        state = const AccessSetup(loaded: true);
        return;
      }
      final map = jsonDecode(raw) as Map<String, Object?>;
      Set<T> names<T extends Enum>(Object? list, List<T> values) => {
        if (list is List)
          for (final n in list) ?values.asNameMap()[n],
      };
      final features = names(map['features'], AccessFeature.values)
        ..retainAll(accessFeaturesFor(ref.read(operatingSystemProvider)));
      state = AccessSetup(
        loaded: true,
        features: features.isEmpty ? null : features,
        phoneMode: PhoneConfirmMode.values.asNameMap()[map['phoneMode']],
        skipped: names(map['skipped'], AccessItem.values),
        reviewAll: map['reviewAll'] == true,
        reviewed: names(map['reviewed'], AccessItem.values),
        pendingDnd: map['pendingDnd'] == true && features.contains(AccessFeature.phone),
      );
    } catch (_) {
      if (ref.mounted) state = const AccessSetup(loaded: true);
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final features = state.features;
      if (features == null) {
        await prefs.remove(prefsKey);
      } else {
        await prefs.setString(
          prefsKey,
          jsonEncode({
            if (state.phoneMode != null) 'phoneMode': state.phoneMode!.name,
            'features': [for (final f in features) f.name],
            'skipped': [for (final i in state.skipped) i.name],
            if (state.reviewAll) 'reviewAll': true,
            if (state.pendingDnd) 'pendingDnd': true,
            if (state.reviewAll) 'reviewed': [for (final i in state.reviewed) i.name],
          }),
        );
      }
    } catch (_) {}
  }

  /// Keep the choice across a trip to Settings. Don't apply a phone policy
  /// until accessibility has actually been enabled.
  Future<void> choose(Set<AccessFeature> features, {PhoneConfirmMode? phoneMode}) async {
    state = AccessSetup(loaded: true, features: {...features}, phoneMode: phoneMode);
    await _save();
  }

  Future<void> startReview() async {
    state = AccessSetup(
      loaded: true,
      features: accessFeaturesFor(ref.read(operatingSystemProvider)).toSet(),
      reviewAll: true,
    );
    await _save();
  }

  Future<void> recordPhoneMode(PhoneConfirmMode mode) async {
    _record(phoneMode: mode);
    await _save();
  }

  Future<void> markReviewed(AccessItem item) async {
    _record(reviewed: {...state.reviewed, item}, skipped: {...state.skipped}..remove(item));
    await _save();
  }

  Future<void> skip(AccessItem item) async {
    _record(reviewed: {...state.reviewed}..remove(item), skipped: {...state.skipped, item});
    await _save();
  }

  void _record({
    PhoneConfirmMode? phoneMode,
    Set<AccessItem>? reviewed,
    Set<AccessItem>? skipped,
    bool pendingDnd = false,
  }) {
    state = AccessSetup(
      loaded: true,
      features: state.features,
      phoneMode: phoneMode ?? state.phoneMode,
      skipped: skipped ?? state.skipped,
      reviewAll: state.reviewAll,
      reviewed: reviewed ?? state.reviewed,
      pendingDnd: pendingDnd,
    );
  }

  /// The step is over.
  Future<void> clear() async {
    state = const AccessSetup(loaded: true);
    await _save();
  }

  /// 「继续」 on the summary: what was picked is turned on from readings taken
  /// now (an item turned on from the summary counts), and the step is over
  /// only once the settings that changes are written — killed before then,
  /// the next launch comes back to the step. Asked again meanwhile, it is the
  /// same run.
  Future<void> finish() => _finishing ??= _finish().whenComplete(() => _finishing = null);

  Future<void> _finish() async {
    final readings = await ref.read(accessReadingsProvider.notifier).refresh();
    if (!state.pendingDnd) await apply(readings);
    if (state.features?.contains(AccessFeature.phone) == true &&
        state.permits(AccessItem.accessibility) &&
        readings.accessibility == true &&
        ref.read(accessDndDeviceReadyProvider) &&
        ref.read(phoneProvider).status.background.effectiveMode == PhonePrivilegedMode.off) {
      _record(pendingDnd: true);
      await _save();
    } else {
      await clear();
    }
  }

  /// Only enable a selected feature after its actual system grant. Restart
  /// once if running mounts or tools need to pick up the change.
  Future<void> apply(AccessReadings readings) async {
    final features = state.features ?? const <AccessFeature>{};
    // Each on its own: one that fails (no native side) leaves the others.
    Future<T?> attempt<T>(Future<T> Function() step) async {
      try {
        return await step();
      } catch (_) {
        return null;
      }
    }

    var restart = false;
    if (features.contains(AccessFeature.files) &&
        state.permits(AccessItem.storage) &&
        readings.storage == true &&
        !ref.read(settingsProvider).phoneStorage) {
      await attempt(() => ref.read(settingsProvider.notifier).setPhoneStorage(true));
      restart = true;
    }
    var restarting = false;
    if (features.contains(AccessFeature.phone) &&
        state.permits(AccessItem.accessibility) &&
        readings.accessibility == true &&
        ref.read(phoneProvider).disclosureAccepted) {
      final phone = ref.read(phoneProvider.notifier);
      if (state.phoneMode case final mode?) {
        await attempt(() => phone.chooseConfirmMode(mode));
      }
      if (!ref.read(phoneProvider).status.enabled) {
        restarting = (await attempt(() => phone.setEnabled(true)))?.restarting ?? false;
      }
    }
    if (features.contains(AccessFeature.systemActions)) {
      await attempt(() => ref.read(systemActionsProvider.notifier).setEnabled(true));
    }
    final phase = ref.read(localRuntimeProvider).status.phase;
    if (restart && !restarting && (phase == RuntimePhase.running || phase == RuntimePhase.starting)) {
      unawaited(EngineControl.restart(ref.container));
    }
  }
}
