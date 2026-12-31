package dsh.app.phone.background

import dsh.app.i18n.AppStrings
import dsh.app.R
import dsh.app.MainActivity
import dsh.app.diagnostics.ConnectionEvidence
import dsh.app.diagnostics.DiagnosticsEvidence
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Process
import android.os.SystemClock
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.provider.Settings
import dsh.app.phone.PhoneControl
import dsh.app.phone.PhoneAppIdentity
import dsh.app.phone.PhoneDiagnosticsLog
import dsh.app.phone.a11y.MlKitLocalOcr
import java.util.concurrent.Executors
import java.util.concurrent.Future
import java.util.concurrent.FutureTask
import dsh.app.phone.PhoneTasks
import rikka.sui.Sui

/**
 * The 不打扰模式 surface the core's `PhonePlugin` calls into: the `background` block of `status`,
 * and the actions behind `setBackgroundMode`, `requestShizukuPermission`, `adbStartPairing`,
 * `adbPair`, `adbConnect`. It owns the shared Shizuku/Sui, self-ADB and explicit root starters.
 *
 * Admission is only: a mode other than off, Android 14+, and the selected channel connected and
 * authorized ([BackgroundPolicy.capacity]), minus real momentary occupancy. Choosing a channel
 * connects it and nothing more; real display/input failures come back from the task's own
 * operation with their error codes. An unconfirmed release remains bound to its original peer
 * until release succeeds or the peer is known to have lost its displays.
 */
class BackgroundControl private constructor(context: Context) {
    private val app = context.applicationContext

    @Volatile var onStatusChanged: () -> Unit = {}

    private val keepGuard = Any()
    private var transportUsers = 0
    internal class SelfCheckBorrow internal constructor(
        val channel: PrivilegedChannel,
        internal val selection: PrivilegedKeepState.Ticket,
    ) {
        internal var returned = false
    }
    @Volatile private var selfCheckBorrow: SelfCheckBorrow? = null

    // These reservations cover actual setup/self-check/grant bodies, including their cleanup finally.
    private fun beginTransportUse(): Boolean = synchronized(keepGuard) {
        if (selfCheckBorrow != null || selectingResource || interruptRequested) false
        else { transportUsers++; true }
    }
    private fun endTransportUse() {
        synchronized(keepGuard) { check(transportUsers > 0); transportUsers-- }
        finishInterrupt()
    }

    /** Capture only an already-published peer; this never connects or restores consent. */
    internal fun tryBorrowSelfCheck(): SelfCheckBorrow? {
        val borrowed = synchronized(this) {
            synchronized(keepGuard) {
                if (taskResource.occupied || selectingResource || interruptRequested || interruptFinishing ||
                    selfCheckBorrow != null || transportUsers != 0 || restoring != null || selectionChange != null) return null
                val current = channel ?: return null
                if (mode !in PrivilegedKeepState.MODES) return null
                SelfCheckBorrow(current, keep.selectionTicket()).also { selfCheckBorrow = it }
            }
        }
        // Starter identity is checked outside controller locks; the reservation blocks new setup.
        val published = when (borrowed.selection.mode) {
            "root" -> rootLazy.isInitialized() && root.isPublished(borrowed.channel)
            "adb" -> adbLazy.isInitialized() && adb.isPublished(borrowed.channel)
            "shizuku", "sui" -> shizukuLazy.isInitialized() && shizuku.isPublished(borrowed.channel)
            else -> false
        }
        if (!published || !selfCheckBorrowCurrent(borrowed)) {
            synchronized(keepGuard) {
                if (selfCheckBorrow === borrowed) {
                    borrowed.returned = true
                    selfCheckBorrow = null
                }
            }
            // Start may run on main. Failed local reservation must never disconnect there.
            recovery.execute { finishInterrupt() }
            return null
        }
        return borrowed
    }

    internal fun selfCheckBorrowCurrent(borrowed: SelfCheckBorrow): Boolean = synchronized(keepGuard) {
        selfCheckBorrow === borrowed && !interruptRequested && keep.selectionCurrent(borrowed.selection)
    }

    /** Coordinator worker only; still holds its registry reservation during pending disconnect. */
    internal fun releaseSelfCheckBorrow(borrowed: SelfCheckBorrow): Boolean {
        val released = synchronized(keepGuard) {
            if (borrowed.returned) true
            else if (selfCheckBorrow !== borrowed) false
            else { borrowed.returned = true; selfCheckBorrow = null; true }
        }
        // The run's screen is released, or its channel was discarded. A disconnect failure keeps the
        // existing interrupt gate closed; it must not turn a returned borrow into a false result.
        if (released) runCatching { finishInterrupt() }
        return released
    }

    private fun transportBusy(): Map<String, Any?> = mapOf("ok" to false,
        "reason" to AppStrings.get(app, R.string.phone_background_cleanup_busy))
    private val preferenceGuard = Any()
    private val viewportPrefs = app.getSharedPreferences("phone-background-viewport", Context.MODE_PRIVATE)
    @Volatile private var viewport = BackgroundPolicy.Viewport.parse(
        runCatching { viewportPrefs.getString("preset", "portrait") }.getOrNull()) ?: BackgroundPolicy.Viewport.PORTRAIT
    private val parallelPrefs = app.getSharedPreferences("phone-background-parallelism", Context.MODE_PRIVATE)
    @Volatile private var parallelLimit = parallelPrefs.getInt("limit", 1)
    @Volatile private var selectionChange: Any? = null
    private val keepPrefs = app.getSharedPreferences("phone-privileged-keep", Context.MODE_PRIVATE)
    private val keep = PrivilegedKeepState(keepPrefs.getString("keptMode", "off") ?: "off",
        PhoneControl.switchedOn(app), Build.VERSION.SDK_INT >= BackgroundPolicy.MIN_SDK)
    private val recoveryLazy = lazy {
        Executors.newSingleThreadExecutor { r -> Thread(r, "dsh-privileged-keep").apply { isDaemon = true } }.also { exec ->
            // The journal of the removed resource-recovery admission. Delete off-main once recovery runs.
            exec.execute { runCatching { app.deleteSharedPreferences("phone-background-resources") } }
        }
    }
    private val recovery by recoveryLazy
    // Pairing from the App and from the notification share one queue: an older attempt can't
    // stop a newer one's discovery, and its result can't replace the newer one's notification.
    private val pairing by lazy { Executors.newSingleThreadExecutor { r -> Thread(r, "dsh-adb-pair").apply { isDaemon = true } } }
    @Volatile private var restoring: FutureTask<PrivilegedChannel?>? = null
    private var restoringTicket: PrivilegedKeepState.Ticket? = null
    private var restoreAgain = false
    private val networkGuard = Any()
    private var networkCallback: ConnectivityManager.NetworkCallback? = null

    // Only an actual failed attempt records a transport error.
    private val gate = BackgroundGateState()
    private val shizukuLazy = lazy {
        ShizukuStarter(app, {
            synchronized(keepGuard) { if (mode == "shizuku" || mode == "sui") gate.reset() }
        }, ::sharedChannelLost) { transportChanged("sharedApi") }
    }
    private val shizuku: ShizukuStarter by shizukuLazy
    private val adbLazy = lazy { AdbStarter(app) { transportChanged("adb") } }
    private val adb: AdbStarter by adbLazy
    private val rootLazy = lazy { RootStarter(app) { transportChanged("root") } }
    private val root: RootStarter by rootLazy

    private val mode: String get() = keep.mode
    @Volatile private var rootSelected = mode == "root"
    @Volatile private var channel: PrivilegedChannel? = null
    private val taskResource = BackgroundTaskSlot<BackgroundDisplay, PrivilegedChannel>(this)
    // Lock order: this -> keepGuard -> previewGuard (either prefix may be omitted). Never IPC or a reverse lock under previewGuard.
    private val previewGuard = Any()
    @Volatile private var previewTargets = emptyMap<Long, BackgroundPreviewTarget>()
    @Volatile var onPreviewChanged: () -> Unit = {}
    @Volatile internal var onScopedCleanupRequired: (List<PhoneTasks.Owner>) -> Unit = {}
    @Volatile internal var localOcrAllowed: (PhoneTasks.Owner, PhoneAppIdentity) -> Boolean = { _, _ -> false }

    internal fun hasTask(owner: PhoneTasks.Owner): Boolean = taskResource.find(owner) != null

    internal fun ownsTask(owner: PhoneTasks.Owner): Boolean = taskResource.owned(owner) != null

    /** Snapshot only confirmed task displays. Dispatch can recheck under a Tasks lock, so never
     * enter the controller or session registry here. The publication is independent of preview settings. */
    internal fun runningDisplayOwners(): List<PhoneTasks.Owner> =
        previewTargets.values.mapNotNull { it.taskOwner }.filter { continuingDriver(it) != null }

    internal fun continuingDriver(owner: PhoneTasks.Owner): BackgroundDisplay? {
        if (!owner.active || interruptRequested || mode == "off") return null
        val target = previewTargets[owner.taskId] ?: return null
        if (target.taskOwner?.lifecycle != owner.lifecycle || target.channel !== channel ||
            target.channel.resourcesGone || target.channel.backgroundLimit <= 0) return null
        return target.driver.takeIf { it.canContinue(target.channel) }
    }

    internal fun handoffToMain(owner: PhoneTasks.Owner, allowed: () -> Boolean): BackgroundTaskHandoff {
        val record = synchronized(this) {
            val exact = taskResource.owned(owner)
                ?: return BackgroundTaskHandoff(HandoffMoveState.NOT_MOVED, reason = "displayUnavailable")
            exact.sealed = true
            exact.driver.seal() // Fence input and preview before the transport can move anything.
            exact
        }
        // Even a refused or unconfirmed move leaves the driver sealed. Retire cached pixels first.
        if (withdrawPreviewTarget(record.driver)) onPreviewChanged()
        val receipt = record.driver.handoffToMain(allowed)
        if (receipt.state != HandoffMoveState.MOVED || receipt.packageName == null) return receipt
        // A moved app is not a released display. Keep a failed slot sealed for exact-owner cleanup.
        if (!taskResource.releaseSealed(listOf(record)) { it.release() }) {
            return BackgroundTaskHandoff(HandoffMoveState.UNCONFIRMED, reason = "releaseUnconfirmed")
        }
        notifyChanged()
        return receipt
    }

    fun previewTarget(taskId: Long): BackgroundPreviewTarget? = previewTargets[taskId]

    /** Memory publication only; callers notify after releasing controller locks. */
    private fun replaceChannel(value: PrivilegedChannel?): Boolean = synchronized(previewGuard) {
        if (channel === value) false else {
            channel = value
            previewTargets = emptyMap()
            true
        }
    }

    /** Ready belongs to its original record; it does not select a preview consumer. */
    private fun publishPreviewTarget(record: BackgroundTaskSlot.TaskResource<BackgroundDisplay, PrivilegedChannel>,
                                     value: PrivilegedChannel) {
        val changed = synchronized(this) {
            synchronized(previewGuard) {
                val active = record.driver
                val taskId = record.owner.taskId
                if (!taskResource.current(record) || channel !== value || value.backgroundLimit == 0 || !active.previewAvailable(value)) false
                else if (previewTargets[taskId]?.let { it.driver === active && it.channel === value } == true) false
                else {
                    previewTargets = previewTargets + (taskId to BackgroundPreviewTarget(taskId, active.ownerToken, value, active, record.owner))
                    true
                }
            }
        }
        if (changed) onPreviewChanged()
    }

    /** Called after sealing dispatch; no callback or platform work here. */
    private fun withdrawPreviewTarget(value: BackgroundDisplay): Boolean = synchronized(previewGuard) {
        val old = previewTargets.entries.firstOrNull { it.value.driver === value } ?: return false
        previewTargets = previewTargets - old.key
        true
    }
    @Volatile private var interruptRequested = false
    @Volatile private var selectingResource = false
    private var interruptFinishing = false
    private var interruptStopping = false

    /** Disconnect a failed settings or self-check channel after its exclusive use. */
    internal fun discardPeer(peer: PrivilegedChannel, reason: String = "selfCheckCleanup") {
        var withdrawn = false
        val changed = synchronized(this) {
            for (record in taskResource.evict(peer)) {
                record.driver.seal()
                withdrawn = withdrawPreviewTarget(record.driver) || withdrawn
            }
            synchronized(keepGuard) { channel === peer && replaceChannel(null) }
        }
        if (changed && peer.backgroundLimit > 0) evidence(mode, "disconnect", reason, "closed")
        if (changed || withdrawn) onPreviewChanged()
        if (shizukuLazy.isInitialized()) shizuku.disconnectIfCurrent(peer)
        if (adbLazy.isInitialized()) adb.disconnectIfCurrent(peer)
        if (rootLazy.isInitialized()) root.disconnectIfCurrent(peer)
        peer.close()
        notifyChanged()
    }

    private fun notifyChanged() = runCatching { onStatusChanged() }

    private fun evidence(selected: String, phase: String, code: String?, outcome: String) {
        runCatching {
            val reason = ConnectionEvidence.reason(code, if (phase == "display") "displayOpenFailed" else "unavailable")
            DiagnosticsEvidence.record(app, "connectionEvents", mapOf(
                "mode" to selected, "phase" to phase, "reason" to reason, "outcome" to outcome,
            ))
        }
    }

    private fun androidOk(): Boolean = Build.VERSION.SDK_INT >= BackgroundPolicy.MIN_SDK

    // ---- status ------------------------------------------------------------

    internal data class StatusSnapshot(
        val map: Map<String, Any?>,
        val shizuku: ShizukuStatus,
        val adb: AdbStatus,
    )

    /** The `background` sub-map of the `dsh/phone` `status` method. */
    fun status(): Map<String, Any?> = statusSnapshot().map

    internal fun statusSnapshot(): StatusSnapshot = statusSnapshot(channel?.alive() == true)

    private fun statusSnapshot(connected: Boolean): StatusSnapshot = buildBackgroundStatusSnapshot(
        mode = mode,
        androidOk = androidOk(),
        selectingResource = selectingResource,
        rootSelected = rootSelected,
        secureSettingsGranted = secureSettingsGranted(),
        viewportPreset = viewport.preset,
        keepMap = keep.map(connected),
        connected = connected,
        readShizuku = shizuku::status,
        readAdb = adb::status,
        readRoot = root::status,
        shizukuReason = shizuku::reason,
        adbReason = adb::reason,
        rootReason = ::rootReason,
        connectionReason = { connectionReason(connected) },
        providerMismatch = { expected, actual -> AppStrings.get(app, R.string.background_provider_mismatch, expected, actual) },
        notReady = { AppStrings.get(app, R.string.background_not_ready) },
        unreadyText = { unready ->
            AppStrings.get(
                app,
                when (unready) {
                    BackgroundPolicy.Unready.OFF -> R.string.background_off
                    BackgroundPolicy.Unready.ANDROID -> R.string.background_requires_android
                    BackgroundPolicy.Unready.SWITCHING -> R.string.background_gate_checking
                    BackgroundPolicy.Unready.UNKNOWN_MODE -> R.string.background_unknown_mode
                    BackgroundPolicy.Unready.CHANNEL -> R.string.background_not_ready
                },
            )
        },
        rootLegacyClient = { AppStrings.get(app, R.string.background_root_legacy_client) },
    )

    /** A kept channel that is down, or the last connection failure while no channel is live. */
    private fun connectionReason(connected: Boolean = channel?.alive() == true): String? {
        if (connected) return null
        if (keep.connectionUnavailable(false)) return AppStrings.get(app, R.string.background_not_ready)
        return gate.snapshot.connectionError?.let { AppStrings.get(app, it) }
    }

    /** A failed connection attempt: the starter's own stage, never a capability verdict. */
    private fun setupFailureResource(code: String?): Int = when (code) {
        "bindTimeout" -> R.string.background_setup_bind_timeout
        "unbindTimeout", "bindingBusy" -> R.string.background_setup_unbind_wait
        "unbindFailed", "unbindDispatchFailed" -> R.string.background_setup_unbind_failed
        "bindFailed", "bindDispatchFailed", "mainThread" -> R.string.background_setup_bind_failed
        "noBinder", "binderDied" -> R.string.background_setup_disconnected
        "probeFailed", "probeRejected" -> R.string.background_setup_probe_failed
        "serviceRejected" -> R.string.background_setup_rejected
        "muxFailed" -> R.string.background_setup_protocol_failed
        "noResponse" -> R.string.background_no_response
        "protocolMismatch" -> R.string.background_setup_old_service
        "serviceUnavailable" -> R.string.background_shizuku_stopped
        "permissionDenied" -> R.string.background_shizuku_permission
        "cancelled", "interrupted" -> R.string.background_selection_cancelled
        else -> R.string.background_not_ready
    }

    private fun rootReason(status: RootStatus = root.status()): String? {
        if (status.connected) return null
        val resource = when {
            status.starting -> R.string.background_root_starting
            !status.checked -> R.string.background_root_not_selected
            status.reasonCode == "rootTimeout" -> R.string.background_root_timeout
            status.reasonCode == "rootCancelled" -> R.string.background_root_cancelled
            status.reasonCode == "rootIdentityMismatch" -> R.string.background_root_identity
            status.reasonCode == "rootDisconnected" -> R.string.background_root_disconnected
            status.reasonCode == "rootGrantFailed" -> R.string.background_root_grant_failed
            else -> R.string.background_root_failed
        }
        return AppStrings.get(app, resource)
    }

    internal data class Parallelism(val configuredLimit: Int, val effectiveLimit: Int, val reason: String?) {
        fun map(heldSlots: Int): Map<String, Any?> = mapOf("v" to 1,
            "configuredLimit" to configuredLimit, "effectiveLimit" to effectiveLimit,
            "heldSlots" to heldSlots, "reason" to reason)
    }

    /** Main-thread delivery check: only reads the already published preference. */
    internal fun configuredParallelLimit(): Int = parallelLimit

    /** Registry-safe memory snapshot: no controller locks, IPC, permission query or disk. */
    internal fun parallelism(): Parallelism {
        val configured = parallelLimit
        val busy = selfCheckBorrow != null || selectingResource || interruptRequested ||
            selectionChange != null || restoring?.isDone == false
        val capacity = BackgroundPolicy.capacity(mode, androidOk(), busy, channel?.backgroundLimit ?: 0, configured)
        return Parallelism(configured, capacity.effective, capacity.reason)
    }

    // ---- actions -----------------------------------------------------------

    /** Save before publication; existing logical leases and original resources remain owned. */
    internal fun setBackgroundParallelLimit(value: Any?): Map<String, Any?> {
        if (value !is Int || value !in 1..3)
            return mapOf("ok" to false, "reason" to AppStrings.get(app, R.string.background_parallel_limit_invalid))
        val saved = synchronized(preferenceGuard) {
            if (!parallelPrefs.edit().putInt("limit", value).commit()) false
            else { parallelLimit = value; true }
        }
        return if (saved) mapOf("ok" to true)
        else mapOf("ok" to false, "reason" to AppStrings.get(app, R.string.background_parallel_limit_save_failed))
    }

    /** Preference only. Existing drivers keep their captured viewport until released. */
    fun setBackgroundViewport(value: Any?): Map<String, Any?> {
        val selected = BackgroundPolicy.Viewport.parse(value)
            ?: return mapOf("ok" to false, "reason" to AppStrings.get(app, R.string.background_viewport_invalid))
        val saved = synchronized(preferenceGuard) {
            if (!viewportPrefs.edit().putString("preset", selected.preset).commit()) false
            else { viewport = selected; true }
        }
        if (saved) notifyChanged()
        return if (saved) mapOf("ok" to true)
            else mapOf("ok" to false, "reason" to AppStrings.get(app, R.string.background_viewport_save_failed))
    }

    fun setBackgroundMode(newMode: String, mayStart: () -> Boolean = { true }): Map<String, Any?> {
        if (!beginTransportUse()) return transportBusy()
        try {
            val provider = sharedProvider(newMode)
            val selected = PrivilegedPathPolicy.canonicalMode(newMode, provider)
                ?: return mapOf("ok" to false, "reason" to AppStrings.get(app, R.string.background_unknown_mode))
            if (selected == "sui" && provider != ShizukuStatus.SUI) {
                return mapOf("ok" to false, "reason" to AppStrings.get(app, R.string.background_sui_not_provider))
            }
            if (selected != "off" && !androidOk()) return mapOf("ok" to false, "reason" to AppStrings.get(app, R.string.background_requires_android))
            val previousMode = mode
            val changing = selected != previousMode || selected == "off"
            synchronized(this) {
                synchronized(keepGuard) {
                    if (selectingResource || interruptRequested || selfCheckBorrow != null ||
                        transportUsers != 1 || restoring != null || selectionChange != null || !changing && taskResource.occupied) return transportBusy()
                    // Same-mode rechecks reserve the selection too, before any connection work.
                    selectingResource = true
                    if (changing) taskResource.seal().forEach { it.driver.seal() }
                }
            }
            try {
                if (changing && !releaseTaskScreens(null)) return transportBusy()
                val (selection, transition, previewChanged) = synchronized(this) {
                    synchronized(keepGuard) {
                        if (!mayStart() || selectionChange != null) return keepFailure("selectionChanged")
                        val leaving = if (mode == "sui") "shizuku" else mode
                        val owner = if (changing) Any().also { selectionChange = it } else null
                        keep.select(selected)
                        rootSelected = selected == "root"
                        val changed = changing && replaceChannel(null)
                        Triple(keep.selectionTicket(), owner?.let { it to leaving }, changed)
                    }
                }
                if (previewChanged) {
                    evidence(previousMode, "disconnect", if (selected == "off") "disabled" else "modeChanged", "closed")
                    onPreviewChanged()
                }
                if (transition != null) {
                    try {
                        // Retire the old family before admitting new borrowers; no long IPC under keepGuard.
                        disconnectTransports { selected == "off" || it == transition.second }
                        gate.reset()
                    } finally {
                        val finished = synchronized(keepGuard) {
                            if (selectionChange !== transition.first) false
                            else { selectionChange = null; true }
                        }
                        // configure() may have changed keep generation while cleanup ran. The transition
                        // owns its own completion, and a newly saved keep must get another restore chance.
                        if (finished) restoreKeptChannel()
                    }
                }
                val allowed = { mayStart() && !interruptRequested && selectionChange == null && keep.selectionCurrent(selection) }
                val cleared = synchronized(preferenceGuard) {
                    keep.keptMode != "off" || keepPrefs.edit().putString("keptMode", "off").commit()
                }
                updateKeepListeners()
                if (!cleared) { notifyChanged(); return keepFailure("persistenceFailed") }
                when (selected) {
                    "off" -> { notifyChanged(); return mapOf("ok" to true) }
                    "shizuku", "sui" -> shizuku.ensureListeners()
                    // 不打扰模式's only su; tasks just connect() to what it leaves.
                    "root" -> root.start(allowed)?.let { connected ->
                        val changed = synchronized(this) {
                            synchronized(keepGuard) { allowed() && replaceChannel(connected) }
                        }
                        if (changed) onPreviewChanged()
                    }
                }
                notifyChanged()
                if (!allowed()) return keepFailure("selectionChanged")
                // Connect now so a missing grant or a dead service shows at once. Choosing the channel
                // already in use is the settings page's recheck: the same connect and one round trip.
                val failure = connectAndCheck(selection, allowed)
                return mapOf("ok" to (failure == null), "reason" to failure)
            } finally {
                synchronized(this) { selectingResource = false }
                finishInterrupt()
                if (keep.enabled) restoreKeptChannel()
            }
        } finally { endTransportUse() }
    }

    fun requestShizukuPermission(provider: String? = null): Boolean =
        (provider == null || provider == shizuku.status().provider) && shizuku.requestPermission()

    /** Root for the explicit WSS grant; it never changes the background mode. */
    fun prepareRoot(mayStart: () -> Boolean): Map<String, Any?> {
        if (!beginTransportUse()) return transportBusy()
        var ownsSelection = false
        try {
            val original = synchronized(this) {
                synchronized(keepGuard) {
                    if (mode != "root") null
                    else taskResource.boundPeer ?: run {
                        if (transportUsers != 1 || restoring?.isDone == false || selectionChange != null)
                            return transportBusy()
                        selectingResource = true
                        ownsSelection = true
                        null
                    }
                }
            }
            rootSelected = true
            // A different family is an authorized temporary WSS path. Its transport reservation
            // prevents mode switching until finally; the current background peer remains untouched.
            val connected = if (original != null) original.takeIf { mayStart() && it.alive() }
                else root.start { mayStart() && !interruptRequested }
            return if (connected != null) mapOf("ok" to true)
                else mapOf("ok" to false, "reason" to rootReason())
        } finally {
            if (ownsSelection) synchronized(this) { selectingResource = false }
            endTransportUse()
            notifyChanged()
        }
    }

    fun rootGrantSelected(): Boolean = rootSelected

    /** Detach invalidates only the caller's unpublished UI attempt, not borrowed healthy channels. */
    fun cancelUnwantedPending() {
        // Published peers stay pinned.
        if (rootLazy.isInitialized()) root.cancelUnwantedPending()
        if (shizukuLazy.isInitialized()) shizuku.cancelUnwantedPending()
        if (adbLazy.isInitialized()) adb.cancelUnwantedPending()
    }

    fun cancelRootSelection() {
        rootSelected = false
        // Revoke unpublished authorization now; a borrowed resource pin closes only after cleanup.
        if (rootLazy.isInitialized()) root.cancelUnwantedPending()
    }

    private fun secureSettingsGranted(): Boolean =
        app.checkSelfPermission(SecureSettingsGrant.PERMISSION) == PackageManager.PERMISSION_GRANTED

    /** The RPC result isn't the answer: the permission itself is. An existing root connection is required. */
    fun grantRootSecureSettings(): Map<String, Any?> {
        if (!beginTransportUse()) return transportBusy()
        try {
            if (secureSettingsGranted()) return mapOf("ok" to true)
            val ran = root.grantSecureSettings()
            if (secureSettingsGranted()) return mapOf("ok" to true)
            return mapOf("ok" to false, "reason" to ((if (ran) null else rootReason()) ?: AppStrings.get(app, R.string.background_root_grant_failed)))
        } finally { endTransportUse() }
    }

    fun adbStartPairing(): Map<String, Any?> {
        if (!androidOk()) return mapOf("ok" to false, "reason" to AppStrings.get(app, R.string.background_requires_android))
        return pairing.submit<Map<String, Any?>> {
            AdbPairingNotification.show(app)
            adb.startPairing()
        }.get()
    }

    fun adbPair(code: String, port: Int?): Map<String, Any?> = pairing.submit<Map<String, Any?>> { adb.pair(code, port) }.get()

    /** The code typed into the notification: paired after anything queued, its result shown from the queue. */
    fun adbPairFromNotification(code: String) {
        pairing.execute { AdbPairingNotification.showResult(app, adb.pair(code, null)) }
    }

    fun adbConnect(port: Int? = null, mayStart: () -> Boolean = { true }): Map<String, Any?> {
        if (!beginTransportUse()) return transportBusy()
        var ownsSelection = false
        try {
            if (!androidOk()) return mapOf("ok" to false, "reason" to AppStrings.get(app, R.string.background_requires_android))
            if (port != null && port !in 1..65535)
                return mapOf("ok" to false, "reason" to AppStrings.get(app, R.string.background_adb_invalid_port))
            val original = synchronized(this) {
                synchronized(keepGuard) {
                    if (mode != "adb") null
                    else taskResource.boundPeer ?: run {
                        if (transportUsers != 1 || restoring?.isDone == false || selectionChange != null)
                            return transportBusy()
                        selectingResource = true
                        ownsSelection = true
                        null
                    }
                }
            }
            val connected = if (original != null) mayStart() && original.alive()
                else adb.connect(port, mayStart = { mayStart() && !interruptRequested }) != null
            return mapOf("ok" to connected, "reason" to if (connected) null else adb.reason())
        } finally {
            if (ownsSelection) synchronized(this) { selectingResource = false }
            endTransportUse()
            notifyChanged()
        }
    }

    // ---- 自动恢复无障碍 (WRITE_SECURE_SETTINGS through the engine) -------------

    /** The one-tap way to the permission right now ([SecureSettingsGrant.path]). */
    fun grantPath(granted: Boolean): String =
        if (granted) SecureSettingsGrant.GRANTED else SecureSettingsGrant.path(false, shizuku.status(), adb.status())

    /**
     * Has the engine grant the permission over [via] (`shizuku` / `adb`): 不打扰模式's channel when it
     * uses the same starter, else one opened for this and closed after. Blocks (an adb connect can
     * take seconds). Retains this attempt before closing any temporary channel.
     */
    fun grantSecureSettings(via: String, mayStart: () -> Boolean): SecureSettingsGrant.Attempt {
        if (!beginTransportUse()) return SecureSettingsGrant.Attempt.UNAVAILABLE
        try {
            if (!mayStart()) return SecureSettingsGrant.Attempt.CANCELLED
            val sharedApi = via == SecureSettingsGrant.SHIZUKU || via == SecureSettingsGrant.SUI
            val shared = PrivilegedPathPolicy.sharesGrantChannel(mode, via)
            val ch = when {
                shared -> activeChannel(mayStart, transportReserved = true)
                sharedApi -> shizuku.connect(mayStart = mayStart)
                else -> adb.connect(mayStart = mayStart)
            }
            try {
                // A connect may return null because the original UI lease was cancelled.
                if (!mayStart()) return SecureSettingsGrant.Attempt.CANCELLED
                if (ch == null) return SecureSettingsGrant.Attempt.UNAVAILABLE
                val request = Bundle().apply {
                    putString(Proto.OP, Proto.OP_GRANT_SECURE_SETTINGS)
                    putInt(Proto.USER, Process.myUid() / PER_USER_RANGE)
                }
                return runCatching {
                    val response = ch.execute(request)
                    SecureSettingsGrant.attempt(response.getBoolean(Proto.OK), response.getString(Proto.ERROR))
                }.getOrDefault(SecureSettingsGrant.Attempt.UNAVAILABLE)
            } finally {
                // Shared task channels remain owned by their task; only retire this temporary link.
                if (!shared) if (sharedApi) shizuku.disconnectIfCurrent(ch) else adb.disconnectIfCurrent(ch)
            }
        } finally { endTransportUse() }
    }

    fun requestShizukuPermission(then: () -> Unit): Boolean = shizuku.requestPermission(then)

    // ---- task lifecycle (called by the bridge/core) ------------------------

    /** Sessions calls this outside registry/Tasks/worker locks, before acquiring BG leases. */
    internal fun prepareForTask(owner: PhoneTasks.Owner, currentOwner: () -> Boolean): String? {
        if (!currentOwner()) return AppStrings.get(app, R.string.background_selection_cancelled)
        if (mode == "off" || !androidOk()) return unavailableReason()
        synchronized(this) {
            // Reuse does not create a slot or replace a peer. Other WSS users must not revoke it.
            if (taskResource.find(owner) != null) return null
        }
        // A dead Binder can still advertise its old limit until the disconnect callback runs.
        val cached = channel
        if (keep.enabled && (cached == null || cached.backgroundLimit == 0 || cached.resourcesGone)) {
            try { restoreKeptChannel()?.get() } catch (_: InterruptedException) {
                Thread.currentThread().interrupt()
                return AppStrings.get(app, R.string.background_selection_cancelled)
            } catch (_: Exception) { return AppStrings.get(app, R.string.background_not_ready) }
        }
        if (activeChannel(currentOwner) == null || parallelism().effectiveLimit == 0) return unavailableReason()
        return null
    }

    /** The status reason, else the starter's own failed-connect stage; never a self-check verdict. */
    private fun unavailableReason(): String = readiness()
        ?: (if (mode == "shizuku" || mode == "sui") shizuku.connectReasonCode else null)
            ?.let { AppStrings.get(app, setupFailureResource(it)) }
        ?: AppStrings.get(app, R.string.background_not_ready)

    /** Routing allows lazy reconnect of the shared API. No unrelated providers are probed. */
    internal fun readyForRouting(): Boolean {
        val selected = mode
        return selected != "off" && readiness(selected) == null
    }

    private fun readiness(selected: String = mode): String? {
        val channelReason = when (selected) {
            "shizuku", "sui" -> {
                val status = shizuku.status()
                shizuku.reason(status) ?: when (status.provider) {
                    selected -> connectionReason()
                    ShizukuStatus.SUI -> AppStrings.get(app, R.string.background_provider_mismatch, "Shizuku", "Sui")
                    ShizukuStatus.SHIZUKU -> AppStrings.get(app, R.string.background_provider_mismatch, "Sui", "Shizuku")
                    else -> AppStrings.get(app, R.string.background_not_ready)
                }
            }
            "root" -> rootReason() ?: connectionReason()
            "adb" -> adb.reason() ?: connectionReason()
            else -> null
        }
        return when (val unready = BackgroundPolicy.unready(selected, androidOk(), selectingResource, channelReason)) {
            null -> null
            BackgroundPolicy.Unready.OFF -> AppStrings.get(app, R.string.background_off)
            BackgroundPolicy.Unready.ANDROID -> AppStrings.get(app, R.string.background_requires_android)
            BackgroundPolicy.Unready.SWITCHING -> AppStrings.get(app, R.string.background_gate_checking)
            BackgroundPolicy.Unready.CHANNEL -> channelReason
            BackgroundPolicy.Unready.UNKNOWN_MODE -> AppStrings.get(app, R.string.background_unknown_mode)
        }
    }

    /** Read-only original record lookup. No bootstrap, slot acquisition, IPC or target change. */
    fun existingReplayDriver(owner: PhoneTasks.Owner, app: PhoneAppIdentity,
                             currentOwner: () -> Boolean): BackgroundDisplay? {
        fun current() = owner.active && currentOwner() && !Thread.currentThread().isInterrupted
        if (!current() || mode == "off" || !androidOk()) return null
        val record = synchronized(this) {
            synchronized(keepGuard) {
                if (selfCheckBorrow != null || interruptRequested || selectingResource ||
                    restoring?.isDone == false || selectionChange != null) return null
                taskResource.find(owner)?.takeIf { channel === it.peer } ?: return null
            }
        }
        // mayUse consults the original Tasks owner; never call it under controller/keep locks.
        // The driver inspects its original peer/IO state without platform calls.
        if (!record.driver.existingReplayTarget(app) || !current()) return null
        return synchronized(this) {
            synchronized(keepGuard) {
                if (mode == "off" || channel !== record.peer || !taskResource.current(record) ||
                    selfCheckBorrow != null || interruptRequested || selectingResource ||
                    restoring?.isDone == false || selectionChange != null) null else record.driver
            }
        }
    }

    /** The lease already exists. The actual channel returned here becomes this driver's peer. */
    fun driverForTask(owner: PhoneTasks.Owner, currentOwner: () -> Boolean,
                      admitOwner: ((() -> Unit) -> Boolean)): BackgroundDisplay? {
        fun current() = currentOwner() && !Thread.currentThread().isInterrupted
        if (mode == "off" || !androidOk()) return null
        val selection = synchronized(this) {
            synchronized(keepGuard) {
                if (selfCheckBorrow != null || interruptRequested || !current()) return null
                taskResource.find(owner)?.let { return it.driver }
                if (selectingResource || restoring?.isDone == false || selectionChange != null) return null
                keep.selectionTicket()
            }
        }
        fun allowed() = current() && keep.selectionCurrent(selection)
        // Bootstrap before the lease was only preparation. Capture this invocation's actual peer;
        // no controller monitor is held while checking or establishing the authorized channel.
        val peer = activeChannel(::allowed) ?: return null
        val ocr = MlKitLocalOcr.get(app) // First preference read stays outside resource monitors.
        val acquired = synchronized(this) {
            synchronized(keepGuard) {
                if (!allowed() || channel !== peer || selfCheckBorrow != null || interruptRequested ||
                    selectingResource || restoring?.isDone == false || selectionChange != null) return null
                lateinit var record: BackgroundTaskSlot.TaskResource<BackgroundDisplay, PrivilegedChannel>
                record = taskResource.acquire(owner, peer, peer.backgroundLimit, ::allowed) {
                    BackgroundDisplay(
                        channelProvider = { peer },
                        installedPackage = app.packageName,
                        mayUse = { currentOwner() && !interruptRequested },
                        admitUse = { action -> admitOwner { check(!interruptRequested); action() } },
                        viewport = viewport,
                        localOcr = ocr,
                        localOcrAllowed = { target -> localOcrAllowed(owner, target) },
                        onResourceReady = { publishPreviewTarget(record, it) },
                        onDisplayEvent = { created, reason ->
                            evidence(selection.mode, "display", reason, if (created) "ok" else "failed")
                        },
                    )
                } ?: return null
                record
            }
        }
        notifyChanged()
        return acquired.driver
    }

    /** Immediately seals every selected original; null explicitly means all. */
    fun sealTask(expectedTaskId: Long? = null) {
        var changed = false
        synchronized(this) {
            for (record in taskResource.seal(expectedTaskId)) {
                record.driver.seal()
                changed = withdrawPreviewTarget(record.driver) || changed
            }
        }
        if (changed) onPreviewChanged()
    }

    internal fun parkSealedTask(taskId: Long): Boolean = synchronized(this) {
        val record = taskResource.cleanupCandidates().singleOrNull { it.owner.taskId == taskId } ?: return false
        // A failed transport never hands its sealed display to an idle-session keeper.
        !record.peer.needsScopedCleanup && record.driver.parkSealed()
    }

    internal fun deadPeerOwners(): List<PhoneTasks.Owner> = taskResource.deadPeerOwners { it.resourcesGone }

    /** An outstanding receipt keeps the original sealed screen available for cleanup retry. */
    fun endTask(expectedTaskId: Long? = null) {
        check(releaseTaskScreens(expectedTaskId)) { "Task screen release is unconfirmed" }
    }

    private fun releaseTaskScreens(expectedTaskId: Long?): Boolean {
        var previewChanged = false
        val captured = synchronized(this) {
            taskResource.seal(expectedTaskId).onEach {
                it.driver.seal()
                previewChanged = withdrawPreviewTarget(it.driver) || previewChanged
            }
        }
        if (previewChanged) onPreviewChanged()
        val released = taskResource.releaseSealed(captured) { it.release() }
        if (captured.isNotEmpty()) notifyChanged()
        finishInterrupt()
        return released
    }

    /** Keep the gate closed until the logical stop batch has committed outside controller locks. */
    fun requestInterrupt(stopTasks: () -> Unit) {
        var changed = false
        synchronized(this) {
            interruptStopping = true
            interruptRequested = true
            for (record in taskResource.seal()) {
                record.driver.seal()
                changed = withdrawPreviewTarget(record.driver) || changed
            }
        }
        if (changed) onPreviewChanged()
        // The screen-off caller has already stopped the self-check Run. Do not move that
        // cancellation past this boundary: its beforeSend commits under the original Run lock.
        stopTasks()
        synchronized(this) { interruptStopping = false }
        // The caller schedules finishInterrupt on its existing cleanup executor, never on main.
    }

    fun finishInterrupt() {
        synchronized(this) {
            if (!interruptRequested || interruptStopping || interruptFinishing || taskResource.occupied || selectingResource) return
            synchronized(keepGuard) {
                if (selfCheckBorrow != null || transportUsers != 0 || restoring != null || selectionChange != null) return
                interruptFinishing = true
            }
        }
        var disconnected = false
        try {
            disconnectAll(PrivilegedPathPolicy::closesOnInterrupt)
            disconnected = true
        } finally {
            synchronized(this) {
                // Merge overlapping screen-off intents only after the latest logical stop
                // has returned. No new resource can publish while requested stays true.
                // Clearing finishing in this SAME commit prevents a lost cleanup wake-up.
                if (disconnected && !interruptStopping) interruptRequested = false
                interruptFinishing = false
            }
            notifyChanged()
        }
    }

    // ---- channel plumbing --------------------------------------------------

    private fun activeChannel(mayStart: () -> Boolean = { true }, explicit: Boolean = false,
                              transportReserved: Boolean = false): PrivilegedChannel? {
        if (!transportReserved && !beginTransportUse()) return null
        var ownsSelection = false
        var previewChanged = false
        try {
            if (!mayStart() || interruptRequested) return null
            val (selection, cached, bound) = synchronized(this) {
                synchronized(keepGuard) {
                    if (selectionChange != null) return null
                    Triple(keep.selectionTicket(), channel, taskResource.boundPeer)
                }
            }
            // Starter guards may call this; the predicate must not acquire controller locks.
            val allowed = { mayStart() && !interruptRequested && selectionChange == null && keep.selectionCurrent(selection) }
            val selected = selection.mode
            if ((selected == "shizuku" || selected == "sui") && shizuku.status().provider != selected) {
                if (!explicit) evidence(selected, "connect", "providerChanged", "failed")
                return null
            }
            val observed = gate.snapshot
            if (bound != null && cached !== bound) return null
            if (cached?.alive() == true) return synchronized(this) {
                synchronized(keepGuard) {
                    if (!allowed() || channel !== cached) null
                    else { gate.connected(observed); cached }
                }
            }
            // A live task's peer is never replaced under it; that task's end releases the slot.
            if (bound != null || !allowed() || keep.enabled && !explicit) return null
            synchronized(this) {
                synchronized(keepGuard) {
                    if (!allowed() || taskResource.occupied || selfCheckBorrow != null ||
                        transportUsers != 1 || restoring?.isDone == false || selectionChange != null) return null
                    if (!selectingResource) {
                        selectingResource = true
                        ownsSelection = true
                    }
                    // Otherwise the explicit settings caller owns the same existing reservation.
                }
            }
            if (ownsSelection) notifyChanged()
            val connected = when (selected) {
                // A refused older service (still running from before an App update) was unbound with
                // removal by that refusal; the one retry binds the current APK's service.
                "shizuku", "sui" -> shizuku.connect(
                    settingsActive = if (explicit) ::settingsActive else null,
                    mayStart = allowed,
                ) ?: if (!explicit && shizuku.connectReasonCode == "protocolMismatch") shizuku.connect(mayStart = allowed) else null
                "root" -> root.connect()
                "adb" -> adb.connect(mayStart = allowed)
                else -> null
            }
            if (!explicit && (selected == "shizuku" || selected == "sui")) {
                if (connected == null) evidence(selected, "connect", shizuku.connectReasonCode, "failed")
                else if (allowed()) evidence(selected, "connect", "connected", "ok")
            }
            if (connected == null) return null
            return synchronized(this) {
                synchronized(keepGuard) {
                    if (!allowed()) null else {
                        previewChanged = replaceChannel(connected)
                        gate.connected(observed)
                        connected
                    }
                }
            }
        } finally {
            if (ownsSelection) synchronized(this) { selectingResource = false }
            if (previewChanged) onPreviewChanged()
            if (!transportReserved) endTransportUse()
            if (ownsSelection) notifyChanged()
        }
    }

    private fun settingsActive(): Boolean = runCatching {
        PhoneControl.peek()?.run { isEnabled() && !isLocked() } == true
    }.getOrDefault(false)

    private fun disconnectAll(closes: (String) -> Boolean = { true }) {
        val changed = synchronized(this) { synchronized(keepGuard) { replaceChannel(null) } }
        if (changed) {
            if (closes(mode)) evidence(mode, "disconnect", "screenOff", "closed")
            onPreviewChanged()
        }
        disconnectTransports(closes)
    }

    private fun disconnectTransports(closes: (String) -> Boolean) {
        if (closes("shizuku") && shizukuLazy.isInitialized()) shizuku.disconnect()
        if (closes("adb") && adbLazy.isInitialized()) adb.disconnect()
        if (closes("root") && rootLazy.isInitialized()) root.disconnect()
    }

    /**
     * Settings owns one outer transport use; no task holds the channel (a same-mode recheck is
     * refused while one does). Connects the selected channel and sends it one OP_PROBE. A channel
     * that does not answer is dropped and connected once more; a failure here is the only result.
     * Success means the channel is published and just answered.
     */
    private fun connectAndCheck(selection: PrivilegedKeepState.Ticket, mayStart: () -> Boolean): String? {
        val shared = selection.mode == "shizuku" || selection.mode == "sui"
        val facts = if (shared) shizuku.status() else null
        when (selection.mode) {
            "shizuku", "sui" -> shizuku.reason(checkNotNull(facts))
            "root" -> rootReason()
            "adb" -> adb.reason()
            else -> AppStrings.get(app, R.string.background_off)
        }?.let {
            val code = when {
                facts != null -> if (facts.running) "permissionDenied" else "serviceUnavailable"
                selection.mode == "root" -> root.status().reasonCode
                else -> "unavailable"
            }
            evidence(selection.mode, "connect", code, "failed")
            return it
        }
        val failure = checkSelectedChannel(shared, mayRetry = {
            mayStart() && (!shared || settingsActive())
        }) {
            val peer = connectSelected(selection, mayStart)
            val code = if (peer == null) {
                if (shared) shizuku.connectReasonCode ?: "unavailable" else "unavailable"
            } else probeFailure(peer, shared)?.also { discardPeer(peer, "checkFailed") }
            evidence(selection.mode, "connect", code ?: "connected", if (code == null) "ok" else "failed")
            if (shared && code != null) PhoneDiagnosticsLog.event("background.shizuku.connect_failed", mapOf("reasonCode" to code))
            code
        }
        if (!mayStart()) return AppStrings.get(app, R.string.background_selection_cancelled)
        if (failure != null) {
            val reason = setupFailureResource(failure)
            gate.connectionFailed(reason, mayStart)
            notifyChanged()
            return AppStrings.get(app, reason)
        }
        return null
    }

    private fun connectSelected(selection: PrivilegedKeepState.Ticket, mayStart: () -> Boolean): PrivilegedChannel? {
        val peer = activeChannel(mayStart, explicit = true, transportReserved = true)
        if (peer?.alive() == true || selection.mode != "root" || !mayStart()) return peer
        // Reached only from the user's explicit setBackgroundMode: a dead root peer restarts here.
        root.start(mayStart)?.let { fresh ->
            val changed = synchronized(this) {
                synchronized(keepGuard) { mayStart() && replaceChannel(fresh) }
            }
            if (changed) onPreviewChanged()
        }
        return activeChannel(mayStart, explicit = true, transportReserved = true)
    }

    /** One real round trip on [peer]: the service is there and answers. */
    private fun probeFailure(peer: PrivilegedChannel, shared: Boolean): String? = try {
        if (peer.execute(Bundle().apply { putString(Proto.OP, Proto.OP_PROBE) }).getBoolean(Proto.OK)) null
        else if (shared) "probeRejected" else "noResponse"
    } catch (_: InterruptedException) {
        Thread.currentThread().interrupt()
        "interrupted"
    } catch (e: Exception) {
        if (shared) shizukuFailure("probeFailed", e) else "noResponse"
    }

    // ---- explicit channel keep consent and event-driven recovery ------------

    /** Main-thread intent boundary. The returned ticket is persisted on the short control queue. */
    internal fun changeKeep(selected: String, enabled: Boolean): Pair<PrivilegedKeepState.Ticket?, String?> {
        val failure = when {
            enabled && !androidOk() -> "unsupportedAndroid"
            enabled && !PhoneControl.switchedOn(app) -> "phoneDisabled"
            else -> null
        }
        if (failure != null) return null to failure
        // Checked under the guard keep.select takes: an off or a switch queued just before this tap
        // either lands first (selectionChanged) or resets this consent, never leaves the old mode kept.
        val ticket = synchronized(keepGuard) {
            if (selected != mode || selected !in PrivilegedKeepState.MODES) null
            else keep.configure(if (enabled) selected else "off")
        } ?: return null to "selectionChanged"
        cancelUnwantedPending()
        if (!enabled) { updateKeepListeners(); PrivilegedKeepJob.cancel(app) }
        notifyChanged()
        return ticket to null
    }

    /** A previously disabled phone must not revive an old persisted keep on the next process start. */
    internal fun preparePhoneEnable(): Boolean = PhoneControl.switchedOn(app) || saveKeep(clearKeep())["ok"] == true

    // Sui.init() already ran at startup. Revoking keep on the UI thread needs only that fact,
    // never a Binder ping, permission check or PackageManager lookup.
    private fun sharedProvider(requested: String): String? =
        if ((requested == "shizuku" || requested == "sui") && Sui.isSui()) ShizukuStatus.SUI else null

    internal fun clearKeepForMode(requested: String): PrivilegedKeepState.Ticket? {
        cancelUnwantedPending()
        val selected = PrivilegedPathPolicy.canonicalMode(requested, sharedProvider(requested))
        return if (selected != mode || selected == "off") clearKeep() else null
    }

    /** Called immediately on mode/off intents, before any queued or blocked transport operation. */
    internal fun clearKeep(): PrivilegedKeepState.Ticket {
        val ticket = synchronized(keepGuard) { keep.configure("off") }
        cancelUnwantedPending()
        updateKeepListeners()
        PrivilegedKeepJob.cancel(app)
        notifyChanged()
        return ticket
    }

    internal fun saveKeep(ticket: PrivilegedKeepState.Ticket): Map<String, Any?> {
        val ok: Boolean
        val accepted: Boolean
        synchronized(preferenceGuard) {
            if (!keep.saving(ticket)) return keepFailure("selectionChanged")
            ok = keepPrefs.edit().putString("keptMode", ticket.mode).commit()
            accepted = synchronized(keepGuard) { keep.saved(ticket, ok) }
        }
        if (!accepted) return keepFailure(if (ok) "selectionChanged" else "persistenceFailed")
        updateKeepListeners()
        if (keep.enabled) {
            PrivilegedKeepJob.arm(app)
            restoreKeptChannel()
        }
        notifyChanged()
        return mapOf("ok" to true)
    }

    internal fun keepFailure(code: String): Map<String, Any?> = mapOf("ok" to false, "reasonCode" to code,
        "reason" to AppStrings.get(app, when (code) {
            "phoneDisabled" -> R.string.background_keep_phone_disabled
            "unsupportedAndroid" -> R.string.background_requires_android
            "persistenceFailed" -> R.string.background_keep_save_failed
            else -> R.string.background_selection_cancelled
        }))

    /** Foreground/start/BOOT hook; existing explicit keep consent only. */
    fun restoreKeptChannel(): Future<PrivilegedChannel?>? = restoreKeptChannel(null, null)

    private fun restoreKeptChannel(lost: PrivilegedChannel?, selection: PrivilegedKeepState.Ticket?): Future<PrivilegedChannel?>? {
        if (interruptRequested || !PhoneControl.switchedOn(app) || !androidOk() || !keep.enabled) return null
        if (lost == null) updateKeepListeners()
        synchronized(this) {
            synchronized(keepGuard) {
                if (interruptRequested || selectingResource || selectionChange != null || selfCheckBorrow != null ||
                    transportUsers != 0) return null
                if (lost != null && (channel !== lost || selection == null || !keep.current(selection) ||
                        taskResource.occupied || !MainActivity.inForeground)) return null
                restoring?.let {
                    if (restoringTicket?.let(keep::current) != true) restoreAgain = true
                    return it
                }
                val ticket = keep.begin(SystemClock.elapsedRealtime()) ?: return null
                // The same monitor protects both this reservation and future slot publication.
                // A queued restore retains this exact peer even if its last record later clears.
                val original = taskResource.boundPeer
                val task = FutureTask { restore(ticket, original, foregroundOnly = lost != null) }
                restoring = task
                restoringTicket = ticket
                recovery.execute {
                    try { task.run() } finally {
                        val again = synchronized(keepGuard) {
                            restoring = null; restoringTicket = null
                            restoreAgain.also { restoreAgain = false }
                        }
                        finishInterrupt()
                        if (again) {
                            synchronized(keepGuard) { keep.available(ticket) }
                            restoreKeptChannel()
                        }
                    }
                }
                return task
            }
        }
    }

    private fun restore(ticket: PrivilegedKeepState.Ticket, original: PrivilegedChannel?,
                        foregroundOnly: Boolean): PrivilegedChannel? {
        val observed = gate.snapshot
        var failure: String? = "connectFailed"
        var waiting = false
        var value: PrivilegedChannel? = null
        var previewChanged = false
        fun allowed() = !interruptRequested && !selectingResource && keep.current(ticket) &&
            (!foregroundOnly || MainActivity.inForeground)
        try {
            if (!allowed() || foregroundOnly && !settingsActive()) { failure = "cancelled"; return null }
            value = if (original != null) {
                // No fallback start/connect, even when this original is now dead or unknown.
                original.takeIf { it.alive() }
            } else when (ticket.mode) {
                "root" -> root.start { allowed() }.also {
                    if (it == null) failure = root.status().reasonCode ?: "restoreBusy"
                }
                "sui", "shizuku" -> {
                    val facts = shizuku.status()
                    failure = when {
                        !facts.running -> "serviceUnavailable"
                        facts.provider != ticket.mode -> "providerChanged"
                        !facts.granted -> "permissionRequired"
                        else -> null
                    }
                    if (failure != null) { waiting = true; null }
                    else shizuku.connect(
                        whenAvailable = if (foregroundOnly) null else ({ recoveryAvailable(ticket) }),
                        settingsActive = if (foregroundOnly) ::settingsActive else null,
                        mayStart = { allowed() },
                    ).also { if (it == null) failure = "connectFailed" }
                }
                "adb" -> {
                    val facts = adb.status()
                    if (!facts.paired) { waiting = true; failure = "notPaired"; null }
                    else if (!wifiAvailable()) { waiting = true; failure = "networkUnavailable"; null }
                    else {
                        enableWirelessOnce(ticket, facts.wirelessDebugging)
                        adb.connect(whenAvailable = { recoveryAvailable(ticket) }, mayStart = { allowed() })
                            .also { if (it == null) failure = "connectFailed" }
                    }
                }
                else -> null
            }
            val connected = value?.takeIf { it.alive() }
            synchronized(this) {
                synchronized(keepGuard) {
                    if (selectionChange == null && allowed() && connected != null) {
                        previewChanged = replaceChannel(connected)
                        gate.connected(observed)
                    }
                }
            }
            return value?.takeIf { allowed() && it.alive() }
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
            return null
        } catch (_: Exception) {
            return null
        } finally {
            if (previewChanged) onPreviewChanged()
            val alive = value?.let { channel === it && it.alive() } == true
            synchronized(keepGuard) { keep.complete(ticket, alive, failure, waiting, SystemClock.elapsedRealtime()) }
            if (keep.current(ticket) && (!alive || previewChanged)) {
                val code = when {
                    alive -> "connected"
                    original != null -> "taskBound"
                    failure == "connectFailed" && ticket.mode in setOf("shizuku", "sui") -> shizuku.connectReasonCode ?: failure
                    else -> failure
                }
                evidence(ticket.mode, "recover", code, if (alive) "ok" else if (waiting) "skipped" else "failed")
            }
            notifyChanged()
        }
    }

    /** Only a connect rejected by an older busy owner can register this one-shot callback. */
    private fun recoveryAvailable(ticket: PrivilegedKeepState.Ticket) {
        val run = synchronized(keepGuard) {
            if (!keep.current(ticket)) return
            if (restoring != null) { restoreAgain = true; false }
            else { keep.available(ticket); true }
        }
        if (run) restoreKeptChannel()
    }

    private fun sharedChannelLost(peer: PrivilegedChannel, reason: String) {
        val selection = keep.selectionTicket()
        if (channel !== peer || selection.mode !in setOf("shizuku", "sui")) return
        evidence(selection.mode, "disconnect", reason, "closed")
        // SDK death already calls transportChanged. Exchange failures previously closed silently.
        if (reason == "serverChanged" || reason == "serviceDisconnected") return
        val affected = if (peer.needsScopedCleanup) taskResource.ownersOn(peer) else emptyList()
        if (affected.isNotEmpty()) onScopedCleanupRequired(affected)
        recovery.execute {
            if (channel !== peer || !keep.selectionCurrent(selection)) return@execute
            pruneDeadPreviews()
            notifyChanged()
            val skip = if (affected.isNotEmpty()) "taskBound" else
                exchangeRecoveryBlock(reason, keep.current(selection), taskResource.occupied,
                    MainActivity.inForeground, ::settingsActive)
            if (skip != null) evidence(selection.mode, "recover", skip, "skipped")
            else if (restoreKeptChannel(peer, selection) == null) evidence(selection.mode, "recover", "restoreBusy", "skipped")
        }
    }

    private fun pruneDeadPreviews() {
        // Platform liveness checks stay outside the preview/controller monitors.
        val dead = previewTargets.values.filter { !it.channel.alive() }
        val removed = synchronized(previewGuard) {
            val ids = dead.filter { previewTargets[it.taskId] === it }.map { it.taskId }
            if (ids.isEmpty()) false else { previewTargets = previewTargets - ids.toSet(); true }
        }
        if (removed) onPreviewChanged()
    }

    private fun transportChanged(source: String) {
        if (mode == source || source == "sharedApi" && mode in setOf("sui", "shizuku")) {
            recovery.execute { pruneDeadPreviews() }
        }
        notifyChanged()
        if (keep.enabled && (mode == source || source == "sharedApi" && mode in setOf("sui", "shizuku")))
            restoreKeptChannel()
    }

    private fun wifiAvailable(): Boolean = runCatching {
        val cm = app.getSystemService(ConnectivityManager::class.java)
        cm.allNetworks.any { cm.getNetworkCapabilities(it)?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true }
    }.getOrDefault(false)

    private fun enableWirelessOnce(ticket: PrivilegedKeepState.Ticket, wireless: Boolean?) {
        if (wireless == true || !secureSettingsGranted()) return
        if (runCatching { Settings.Global.getInt(app.contentResolver, Settings.Global.DEVELOPMENT_SETTINGS_ENABLED, 0) }.getOrDefault(0) != 1) return
        if (keep.takeWirelessAttempt(ticket)) runCatching { Settings.Global.putInt(app.contentResolver, "adb_wifi_enabled", 1) }
    }

    private fun updateKeepListeners() {
        if (keep.enabled && mode in setOf("shizuku", "sui")) shizuku.ensureListeners()
        synchronized(networkGuard) {
            val cm = app.getSystemService(ConnectivityManager::class.java)
            if (keep.enabled && mode == "adb") {
                if (networkCallback == null) {
                    val callback = object : ConnectivityManager.NetworkCallback() {
                        override fun onAvailable(network: Network) {
                            notifyChanged()
                            val current = synchronized(networkGuard) { networkCallback === this }
                            if (current && keep.enabled && mode == "adb") restoreKeptChannel()
                        }
                        override fun onLost(network: Network) { notifyChanged() }
                    }
                    runCatching {
                        cm.registerNetworkCallback(NetworkRequest.Builder().addTransportType(NetworkCapabilities.TRANSPORT_WIFI).build(), callback)
                        networkCallback = callback
                    }
                }
            } else {
                networkCallback?.let { runCatching { cm.unregisterNetworkCallback(it) } }
                networkCallback = null
            }
        }
    }

    companion object {
        /** UserHandle.PER_USER_RANGE: a uid's user is uid / this. */
        private const val PER_USER_RANGE = 100_000

        @Volatile private var instance: BackgroundControl? = null

        fun peek(): BackgroundControl? = instance

        /** Cheap preference check so PhoneControl avoids instantiating BackgroundControl when kept mode is off. */
        internal fun hasKeptMode(context: Context): Boolean {
            if (Build.VERSION.SDK_INT < BackgroundPolicy.MIN_SDK) return false
            val app = context.applicationContext
            if (!PhoneControl.switchedOn(app)) return false
            val kept = app.getSharedPreferences("phone-privileged-keep", Context.MODE_PRIVATE)
                .getString("keptMode", "off") ?: "off"
            return kept != "off"
        }

        fun get(context: Context): BackgroundControl =
            instance ?: synchronized(this) {
                instance ?: BackgroundControl(context).also { instance = it }
            }
    }
}

internal fun buildBackgroundStatusSnapshot(
    mode: String,
    androidOk: Boolean,
    selectingResource: Boolean,
    rootSelected: Boolean,
    secureSettingsGranted: Boolean,
    viewportPreset: String,
    keepMap: Map<String, Any?>,
    connected: Boolean,
    readShizuku: () -> ShizukuStatus,
    readAdb: () -> AdbStatus,
    readRoot: () -> RootStatus,
    shizukuReason: (ShizukuStatus) -> String?,
    adbReason: (AdbStatus) -> String?,
    rootReason: (RootStatus) -> String?,
    connectionReason: () -> String?,
    providerMismatch: (expected: String, actual: String) -> String,
    notReady: () -> String,
    unreadyText: (BackgroundPolicy.Unready) -> String,
    rootLegacyClient: () -> String,
): BackgroundControl.StatusSnapshot {
    val shizukuStatus = readShizuku()
    val adbStatus = readAdb()
    val rootStatus = readRoot()
    val channelReason = when (mode) {
        "shizuku", "sui" -> shizukuReason(shizukuStatus) ?: when (shizukuStatus.provider) {
            mode -> connectionReason()
            ShizukuStatus.SUI -> providerMismatch("Shizuku", "Sui")
            ShizukuStatus.SHIZUKU -> providerMismatch("Sui", "Shizuku")
            else -> notReady()
        }
        "root" -> rootReason(rootStatus) ?: connectionReason()
        "adb" -> adbReason(adbStatus) ?: connectionReason()
        else -> null
    }
    val reason = when (val unready = BackgroundPolicy.unready(mode, androidOk, selectingResource, channelReason)) {
        null -> null
        BackgroundPolicy.Unready.CHANNEL -> channelReason
        else -> unreadyText(unready)
    }
    // The legacy field also routes tasks that can lazily reconnect. The settings
    // page must not mistake that preference or a permission callback for a live link.
    val ready = reason == null && (connected || mode != "shizuku" && mode != "sui")
    val map = mapOf(
        "mode" to PrivilegedPathPolicy.legacyMode(mode),
        "ready" to PrivilegedPathPolicy.legacyReady(mode, reason == null),
        "reason" to PrivilegedPathPolicy.legacyReason(mode, reason, rootLegacyClient()),
        "androidOk" to androidOk,
        "viewport" to mapOf("v" to 1, "preset" to viewportPreset),
        "shizuku" to shizukuStatus.map(),
        "adb" to adbStatus.map(),
        "root" to rootStatus.map(),
        "privileged" to mapOf(
            "v" to 1,
            "mode" to mode,
            "ready" to ready,
            "reason" to reason,
            "supportedModes" to PrivilegedPathPolicy.modes,
            "recommendedMode" to PrivilegedPathPolicy.recommended(
                mode, ready, androidOk, shizukuStatus.provider,
                shizukuStatus.running, shizukuStatus.granted, rootSelected,
                rootStatus.connected, adbStatus.paired, adbStatus.wirelessDebugging,
            ),
            "grantPath" to SecureSettingsGrant.privilegedPath(
                secureSettingsGranted, shizukuStatus, adbStatus, rootSelected, rootStatus.connected,
            ),
            "rootSelected" to rootSelected,
            "keep" to keepMap,
        ),
    )
    return BackgroundControl.StatusSnapshot(map, shizukuStatus, adbStatus)
}
