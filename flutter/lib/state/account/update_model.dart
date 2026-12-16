import '../../update/checker.dart' show CheckFailure;
import '../../update/privileged_installer.dart';
import '../../update/release.dart';
import '../../update/version.dart';

// ── Throttle ─────────────────────────────────────────────────────────────────

/// Automatic checks: once a day after one that got an answer, and not more
/// often than every few hours while they keep failing. A clock that went
/// backwards counts as due.
bool isAutoCheckDue({
  required DateTime now,
  DateTime? lastChecked,
  DateTime? lastAttempt,
  Duration interval = const Duration(hours: 24),
  Duration retryAfterFailure = const Duration(hours: 4),
}) {
  bool elapsed(DateTime? since, Duration span) => since == null || now.isBefore(since) || now.difference(since) >= span;
  return elapsed(lastChecked, interval) && elapsed(lastAttempt, retryAfterFailure);
}

// ── State ────────────────────────────────────────────────────────────────────

enum UpdateCheckPhase { idle, checking, upToDate, available, unavailable }

enum UpdateTaskPhase { idle, downloading, verifying, ready, needsPermission, installing, failed }

/// Why the download or install stopped. Text in `ui/update/update_sheet.dart`.
enum UpdateProblem {
  network,
  unavailable,
  checksum,
  noChecksum,
  storage,
  noSpace,
  permissionUnavailable,
  installCancelled,
  installUnconfirmed,
  signature,
  notDsh,
  downgrade,
  incompatible,
  invalid,
  blocked,
  installFailed,
}

class AppUpdateState {
  const AppUpdateState({
    required this.current,
    this.loaded = false,
    this.installable = true,
    this.noticeOnly = false,
    this.autoCheck = true,
    this.flavor,
    this.check = UpdateCheckPhase.idle,
    this.checkFailure,
    this.latest,
    this.skippedVersion,
    this.lastCheckedAt,
    this.task = UpdateTaskPhase.idle,
    this.received = 0,
    this.total,
    this.source,
    this.problem,
    this.apkHere = false,
    this.installedSha256,
    this.patchFailedVersion,
    this.installRoute = UpdateInstallRoute.system,
    this.privilegedStatus = const PrivilegedInstallStatus(),
    this.selfUpdate = const SelfUpdatePending(),
    this.privilegedErrorCode,
    this.loadingInstallStatus = false,
  });

  /// Preferences were read; nothing automatic runs before that.
  final bool loaded;

  /// Whether this build has the APK download and installation path.
  final bool installable;

  /// HarmonyOS checks the feed and offers a release page, never an APK.
  final bool noticeOnly;
  bool get checkable => installable || noticeOnly;

  /// The notice can open only a real web page, without embedded credentials.
  /// A newer feed version alone does not establish an OH installable artifact.
  Uri? get noticePage {
    if (!noticeOnly) return null;
    final page = latest?.pageUrl;
    if (page == null ||
        (page.scheme != 'https' && page.scheme != 'http') ||
        page.host.isEmpty ||
        page.userInfo.isNotEmpty) {
      return null;
    }
    return page;
  }

  final bool autoCheck;

  /// Installed version (native versionName + versionCode).
  final AppVersion current;
  final ApkFlavor? flavor;

  final UpdateCheckPhase check;
  final CheckFailure? checkFailure;

  /// The newest release, only when it is newer than [current].
  final ReleaseInfo? latest;
  final String? skippedVersion;
  final DateTime? lastCheckedAt;

  final UpdateTaskPhase task;
  final int received;
  final int? total;

  /// Mirror the download is coming through.
  final String? source;
  final UpdateProblem? problem;

  /// The verified download is still here in this session: 「导出安装包」 can copy
  /// it out for signing by hand. Cleared with the file, and when the offer it
  /// was downloaded for is replaced.
  final bool apkHere;

  /// SHA-256 of the installed APK, once hashed (only for offers with patches).
  final String? installedSha256;

  /// The release whose patch failed: its whole APK is downloaded instead.
  final String? patchFailedVersion;

  final UpdateInstallRoute installRoute;
  final PrivilegedInstallStatus privilegedStatus;
  final SelfUpdatePending selfUpdate;
  final String? privilegedErrorCode;
  final bool loadingInstallStatus;

  bool get hasSelfUpdateResult => selfUpdate.state != SelfUpdatePendingState.none;
  bool get hasUpdate => latest != null;

  /// The same release from another source counts: the API's `1.2.0` is the manifest's
  /// `1.2.0+N` ([AppVersion.compareTo] reads builds only when both have one).
  bool get isSkipped => latest != null && AppVersion.tryParse(skippedVersion)?.compareTo(latest!.version) == 0;
  ReleaseAsset? get asset => noticeOnly ? null : latest?.apkFor(flavor);

  /// What a download fetches in place of [asset]: the patch from the installed
  /// APK, unless one already failed for this release.
  ReleasePatch? get patch {
    final latest = this.latest;
    if (latest == null || asset == null || latest.version.toString() == patchFailedVersion) return null;
    return latest.patchFor(flavor, installedSha256);
  }

  /// Bytes a download fetches.
  int? get downloadSize => patch?.size ?? asset?.size;

  /// 0..1 while downloading with a known size.
  double? get progress => total == null || total == 0 ? null : (received / total!).clamp(0.0, 1.0);

  bool get busy =>
      task == UpdateTaskPhase.downloading ||
      task == UpdateTaskPhase.verifying ||
      task == UpdateTaskPhase.installing ||
      selfUpdate.unresolved;

  AppUpdateState copyWith({
    bool? loaded,
    bool? installable,
    bool? noticeOnly,
    bool? autoCheck,
    AppVersion? current,
    ApkFlavor? flavor,
    UpdateCheckPhase? check,
    CheckFailure? Function()? checkFailure,
    ReleaseInfo? Function()? latest,
    String? Function()? skippedVersion,
    DateTime? lastCheckedAt,
    UpdateTaskPhase? task,
    int? received,
    int? Function()? total,
    String? Function()? source,
    UpdateProblem? Function()? problem,
    bool? apkHere,
    String? installedSha256,
    String? Function()? patchFailedVersion,
    UpdateInstallRoute? installRoute,
    PrivilegedInstallStatus? privilegedStatus,
    SelfUpdatePending? selfUpdate,
    String? Function()? privilegedErrorCode,
    bool? loadingInstallStatus,
  }) => AppUpdateState(
    loaded: loaded ?? this.loaded,
    installable: installable ?? this.installable,
    noticeOnly: noticeOnly ?? this.noticeOnly,
    autoCheck: autoCheck ?? this.autoCheck,
    current: current ?? this.current,
    flavor: flavor ?? this.flavor,
    check: check ?? this.check,
    checkFailure: checkFailure == null ? this.checkFailure : checkFailure(),
    latest: latest == null ? this.latest : latest(),
    skippedVersion: skippedVersion == null ? this.skippedVersion : skippedVersion(),
    lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
    task: task ?? this.task,
    received: received ?? this.received,
    total: total == null ? this.total : total(),
    source: source == null ? this.source : source(),
    problem: problem == null ? this.problem : problem(),
    apkHere: apkHere ?? this.apkHere,
    installedSha256: installedSha256 ?? this.installedSha256,
    patchFailedVersion: patchFailedVersion == null ? this.patchFailedVersion : patchFailedVersion(),
    installRoute: installRoute ?? this.installRoute,
    privilegedStatus: privilegedStatus ?? this.privilegedStatus,
    selfUpdate: selfUpdate ?? this.selfUpdate,
    privilegedErrorCode: privilegedErrorCode == null ? this.privilegedErrorCode : privilegedErrorCode(),
    loadingInstallStatus: loadingInstallStatus ?? this.loadingInstallStatus,
  );
}
