package dsh.app.runtime

import android.Manifest
import android.app.Activity
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import dsh.app.files.saf.RootMaintenanceActiveException
import dsh.app.files.saf.SafDocumentsUi
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import dsh.app.MainActivity
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry

/** Flutter bridge for the local runtime: MethodChannel `dsh/runtime`, EventChannel `dsh/runtime/events`. */
class RuntimePlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler,
    PluginRegistry.ActivityResultListener,
    PluginRegistry.RequestPermissionsResultListener {

    private lateinit var methods: MethodChannel
    private lateinit var events: EventChannel
    private var boundController: RuntimeController? = null
    private lateinit var appContext: android.content.Context
    private val main = Handler(Looper.getMainLooper())
    private var sink: RuntimeController.EventSink? = null
    private var listenGen = 0L
    private var activity: ActivityPluginBinding? = null
    private var pendingCalendarResult: MethodChannel.Result? = null
    private var pendingStorageResult: MethodChannel.Result? = null
    private var pendingAllFilesResult: MethodChannel.Result? = null
    private var pendingLocationResult: (() -> Unit)? = null
    private val protection get() = AndroidBackgroundProtection.get(appContext)
    private var managedSkillOwner: ManagedSkillOwner? = null
    @Volatile private var engineAttached = false

    private fun bindController(ctrl: RuntimeController): RuntimeController {
        boundController?.let { return it }
        boundController = ctrl
        managedSkillOwner = ctrl.attachManagedSkillOwner()
        return ctrl
    }

    private fun ensureController(): RuntimeController =
        boundController ?: bindController(RuntimeController.get(appContext))

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        engineAttached = true
        methods = MethodChannel(binding.binaryMessenger, "dsh/runtime").also { it.setMethodCallHandler(this) }
        events = EventChannel(binding.binaryMessenger, "dsh/runtime/events").also { it.setStreamHandler(this) }
        RuntimeController.withReady(appContext) { ctrl ->
            main.post { if (engineAttached) bindController(ctrl) }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        engineAttached = false
        listenGen++
        val ctrl = boundController
        boundController = null
        if (ctrl != null) {
            managedSkillOwner?.let { ctrl.detachManagedSkillOwner(it) }
            sink?.let { ctrl.removeSink(it) }
        }
        managedSkillOwner = null
        AndroidBackgroundProtection.peek()?.apply {
            setTurnRunning(false)
            setLocalWorkRunning(false)
        }
        methods.setMethodCallHandler(null)
        events.setStreamHandler(null)
        sink = null
    }

    // ActivityAware

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding
        binding.addActivityResultListener(this)
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity?.removeActivityResultListener(this)
        activity?.removeRequestPermissionsResultListener(this)
        activity = null
        finishLocationRequest()
        finishCalendarRequest()
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = onAttachedToActivity(binding)

    override fun onDetachedFromActivity() {
        onDetachedFromActivityForConfigChanges()
        // Only a permanent detach cancels storage requests. Rotation transfers their callbacks.
        finishStorageRequest()
        finishAllFilesRequest(opened = false)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getStatus" -> {
                val ready = boundController?.takeIf { it.isInitialProbeReady }
                if (ready != null) {
                    result.success(ready.status())
                } else {
                    RuntimeController.withReady(appContext) { ctrl ->
                        val snapshot = ctrl.status()
                        main.post {
                            if (engineAttached) bindController(ctrl)
                            result.success(snapshot)
                        }
                    }
                }
            }
            "installManagedSkill" -> {
                val controller = ensureController()
                val owner = managedSkillOwner
                if (owner == null) result.success(mapOf("result" to null, "current" to false, "reason" to "stale"))
                else controller.installManagedSkill(owner, call.arguments, result::success)
            }
            "cancelManagedSkill" -> {
                val requestId = (call.arguments as? Map<*, *>)?.get("requestId") as? String
                if (requestId != null && requestId.length in 1..200) {
                    val controller = boundController
                    if (controller != null) managedSkillOwner?.let { controller.cancelManagedSkill(it, requestId) }
                }
                result.success(null)
            }
            "install" -> {
                val controller = ensureController()
                // Wait for the initial disk probe outside the monitor so worker completion cannot deadlock.
                controller.awaitInitialProbe()
                synchronized(controller) {
                    // Reserve the same monitor as maintenance before starting its foreground service.
                    if (controller.rootMaintenanceBlocksRuntime()) return result.error("root_maintenance_active", null, null)
                    // A second call must not end the running unpack's foreground service.
                    if (controller.phase == RuntimeController.Phase.INSTALLING) return result.error("install_busy", null, null)
                    val intent = Intent(appContext, DshService::class.java).setAction(DshService.ACTION_INSTALL)
                        .putExtra("upgrade", controller.statusSnapshot()["installedVersion"] != null)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) appContext.startForegroundService(intent)
                    else appContext.startService(intent)
                    controller.install(dropKept = call.argument<Boolean>("dropKept") == true) { error ->
                        appContext.startService(
                            Intent(appContext, DshService::class.java).setAction(DshService.ACTION_INSTALL_DONE)
                                .putExtra(DshService.EXTRA_INSTALL_OK, error == null),
                        )
                        if (error == null) result.success(null) else result.error(runtimeErrorCode(error, "install_failed"), error.message, null)
                    }
                }
            }
            "start" -> {
                val controller = ensureController()
                val env = (call.argument<Map<String, Any?>>("env") ?: emptyMap())
                    .mapNotNull { (k, v) -> v?.toString()?.let { k to it } }.toMap()
                try {
                    controller.start(
                        env,
                        phoneStorage = call.argument<Boolean>("phoneStorage") == true,
                        mode = call.argument<String>("mode"),
                        visualReplies = call.argument<Boolean>("visualReplies") != false,
                    )
                    result.success(null)
                } catch (error: RootMaintenanceActiveException) {
                    result.error("root_maintenance_active", error.message, null)
                }
            }
            "stop" -> {
                ensureController().stop()
                result.success(null)
            }
            "getLogs" -> result.success(ensureController().recentLogs(call.argument<Int>("lines") ?: 500))
            "getLogSnapshot" -> result.success(ensureController().logSnapshot((call.argument<Int>("lines") ?: 300).coerceIn(0, 2000)))
            "discardLegacyBackup" -> ensureController().discardLegacyBackup { error ->
                if (error == null) result.success(null) else result.error("cleanup_failed", error.message, null)
            }
            "reset" -> ensureController().reset(ResetKeep.fromWire(call.argument<List<String>>("keep").orEmpty())) { error ->
                if (error == null) result.success(null) else result.error(runtimeErrorCode(error, "reset_failed"), error.message, null)
            }
            "lastKnownGood" -> ensureController().lastKnownGoodStatus { result.success(it) }
            "restoreLastKnownGood" -> ensureController().restoreLastKnownGood { plan, error ->
                if (error == null) result.success(plan) else result.error(runtimeErrorCode(error, "restore_failed"), error.message, null)
            }
            "thirdPartyPlugins" -> ensureController().thirdPartyPlugins { result.success(it) }
            "disableThirdPartyPlugins" -> ensureController().disableThirdPartyPlugins { disabled, error ->
                if (error == null) result.success(disabled) else result.error(runtimeErrorCode(error, "disable_plugins_failed"), error.message, null)
            }
            "safePreflight" -> ensureController().safePreflight { result.success(it) }
            "moveAside" -> ensureController().moveAside(call.argument<List<String>>("paths") ?: emptyList()) { moved, error ->
                if (error == null) result.success(moved) else result.error(runtimeErrorCode(error, "move_failed"), error.message, null)
            }
            "clearFailure" -> {
                ensureController().clearFailure()
                result.success(null)
            }
            "setAutoSafe" -> {
                ensureController().setAutoSafe(call.argument<Boolean>("enabled") != false)
                result.success(null)
            }
            "setWorkspaceRecovery" -> {
                val enabled = (call.arguments as? Map<*, *>)?.get("enabled") as? Boolean
                if (enabled == null) result.error("workspace_recovery_invalid", "enabled must be a boolean", null)
                else ensureController().setWorkspaceRecovery(enabled) { error ->
                    if (error == null) result.success(null)
                    else result.error(
                        if (error is RuntimeNotStoppedException) "runtime_not_stopped" else "workspace_recovery_save_failed",
                        error.message,
                        null,
                    )
                }
            }
            "setWorkspaceShare", "setRootMaintenance" -> {
                val enabled = (call.arguments as? Map<*, *>)?.get("enabled") as? Boolean
                if (enabled == null) result.error("saf_share_invalid", "enabled must be a boolean", null)
                else {
                    val controller = ensureController()
                    val done: (Throwable?) -> Unit = { error ->
                        if (error == null) result.success(null)
                        else result.error(runtimeErrorCode(error, "saf_share_save_failed"), error.message, null)
                    }
                    if (call.method == "setWorkspaceShare") controller.setWorkspaceShare(enabled, done)
                    else controller.setRootMaintenance(enabled, done)
                }
            }
            "openDocumentsUi" -> {
                val raw = (call.arguments as? Map<*, *>)?.get("scope")
                val scope = raw ?: "workspace"
                if (scope != "workspace" && scope != "rootfs") {
                    result.error("saf_share_invalid", "unknown document scope", null)
                } else result.success(SafDocumentsUi.open(appContext, activity?.activity, scope as String))
            }
            "failureLog" -> result.success(ensureController().failureLog())
            "batteryExempt" -> {
                val pm = appContext.getSystemService(Context.POWER_SERVICE) as PowerManager
                result.success(pm.isIgnoringBatteryOptimizations(appContext.packageName))
            }
            "requestBatteryExempt" -> result.success(requestBatteryExempt())
            "backgroundProtection" -> result.success(protection.status())
            "setBackgroundProtection" -> setBackgroundProtection(call, result)
            "openBackgroundProtectionSettings" -> result.success(openBackgroundProtectionSettings())
            "turnRunning" -> {
                protection.setTurnRunning(call.argument<Boolean>("running") == true)
                result.success(null)
            }
            "localWorkRunning" -> {
                protection.setLocalWorkRunning(call.argument<Boolean>("running") == true)
                result.success(null)
            }
            "backgroundSettings" -> result.success(
                mapOf(
                    "vendor" to VendorSettings.vendorOf(Build.MANUFACTURER, Build.BRAND),
                    "label" to appContext.applicationInfo.loadLabel(appContext.packageManager).toString(),
                ),
            )
            "openBackgroundSettings" -> result.success(openVendorSettings(VendorSettings.Switch.BACKGROUND))
            "openVendorSettings" -> result.success(
                openVendorSettings(VendorSettings.Switch.parse(call.argument<String>("switch")) ?: VendorSettings.Switch.BACKGROUND),
            )
            "networkMetered" -> result.success(networkMetered())
            "storageStatus" -> result.success(PhoneStorage.status(appContext))
            "requestStorage" -> requestStorage(result)
            "calendarGranted" -> result.success(calendarGranted())
            "requestCalendar" -> requestCalendar(result)
            "openAllFilesAccess" -> openAllFilesAccess(result)
            else -> result.notImplemented()
        }
    }

    private fun runtimeErrorCode(error: Throwable, fallback: String): String = when (error) {
        is RootMaintenanceActiveException -> "root_maintenance_active"
        is RuntimeNotStoppedException -> "runtime_not_stopped"
        else -> fallback
    }

    /** The system's "ignore battery optimizations" dialog, else the closest settings page that opens. */
    private fun requestBatteryExempt(): Boolean {
        val packageUri = Uri.parse("package:${appContext.packageName}")
        val host = activity?.activity
        for (intent in listOf(
            Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, packageUri),
            Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS),
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, packageUri),
        )) {
            val started = runCatching {
                if (host != null) host.startActivity(intent)
                else appContext.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }.isSuccess
            if (started) return true
        }
        return false
    }

    /**
     * The vendor's own page for [switch] when one resolves, else this app's system details page:
     * `vendor`, `details`, or null when neither opened.
     */
    private fun openVendorSettings(switch: VendorSettings.Switch): String? {
        val pm = appContext.packageManager
        val packageName = appContext.packageName
        val host = activity?.activity
        fun launch(intent: Intent): Boolean = runCatching {
            if (host != null) host.startActivity(intent)
            else appContext.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }.isSuccess
        val vendor = VendorSettings.vendorOf(Build.MANUFACTURER, Build.BRAND)
        for (page in VendorSettings.pages(vendor, switch)) {
            val cls = page.cls
            val intent = if (cls != null) {
                Intent().setComponent(ComponentName(page.pkg, cls))
            } else {
                Intent(page.action ?: continue).setPackage(page.pkg)
            }
            page.packageExtra?.let { intent.putExtra(it, packageName) }
            page.labelExtra?.let { intent.putExtra(it, appContext.applicationInfo.loadLabel(pm).toString()) }
            val info = runCatching { intent.resolveActivityInfo(pm, 0) }.getOrNull()
            if (info?.exported != true) continue
            if (cls == null) intent.setClassName(info.packageName, info.name)
            if (launch(intent)) return "vendor"
        }
        val details = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
        return if (launch(details)) "details" else null
    }

    /** Whether the active network is metered (mobile data, a metered hotspot); null when unknown. */
    private fun networkMetered(): Boolean? = runCatching {
        val cm = appContext.getSystemService(Context.CONNECTIVITY_SERVICE) as android.net.ConnectivityManager
        if (cm.activeNetwork == null) null else cm.isActiveNetworkMetered
    }.getOrNull()

    /** Android 11+ uses a separate settings screen, never the legacy permission prompt. */
    private fun requestStorage(result: MethodChannel.Result) {
        if (!PhoneStorage.access(appContext).canRequestWrite) return result.success(PhoneStorage.status(appContext))
        val host: Activity = activity?.activity ?: return result.error("no_activity", "no foreground activity", null)
        if (pendingStorageResult != null) return result.error("permission_pending", null, null)
        pendingStorageResult = result
        try {
            host.requestPermissions(
                arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE, Manifest.permission.WRITE_EXTERNAL_STORAGE),
                STORAGE_REQUEST,
            )
        } catch (_: RuntimeException) {
            pendingStorageResult = null
            result.error("permission_request_failed", null, null)
        }
    }

    private fun finishStorageRequest() {
        val result = pendingStorageResult ?: return
        pendingStorageResult = null
        result.success(PhoneStorage.status(appContext))
    }

    private fun openAllFilesAccess(result: MethodChannel.Result) {
        val host = activity?.activity ?: return result.success(false)
        if (pendingAllFilesResult != null) return result.success(false)
        pendingAllFilesResult = result
        for (intent in PhoneStorage.allFilesAccessIntents(appContext)) {
            try {
                host.startActivityForResult(intent, ALL_FILES_REQUEST)
                return
            } catch (_: RuntimeException) {
                // Settings pages can be missing or restricted by the device manufacturer.
            }
        }
        finishAllFilesRequest(opened = false)
    }

    private fun finishAllFilesRequest(opened: Boolean) {
        val result = pendingAllFilesResult ?: return
        pendingAllFilesResult = null
        result.success(opened)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != ALL_FILES_REQUEST) return false
        // Settings returns no grant result. Flutter re-reads storageStatus after this callback.
        finishAllFilesRequest(opened = true)
        return true
    }

    private fun calendarGranted(): Boolean =
        appContext.checkSelfPermission(Manifest.permission.READ_CALENDAR) == PackageManager.PERMISSION_GRANTED

    private fun requestCalendar(result: MethodChannel.Result) {
        if (calendarGranted()) return result.success(true)
        val host = activity?.activity ?: return result.error("no_activity", null, null)
        if (pendingCalendarResult != null) return result.error("permission_pending", null, null)
        pendingCalendarResult = result
        try {
            host.requestPermissions(arrayOf(Manifest.permission.READ_CALENDAR), CALENDAR_REQUEST)
        } catch (_: RuntimeException) {
            pendingCalendarResult = null
            result.error("permission_request_failed", null, null)
        }
    }

    private fun finishCalendarRequest() {
        val result = pendingCalendarResult ?: return
        pendingCalendarResult = null
        result.success(calendarGranted())
    }

    private fun setBackgroundProtection(call: MethodCall, result: MethodChannel.Result) {
        val locationEnabled = call.argument<Boolean>("locationEnabled")
        protection.setEnabled(call.argument<Boolean>("audioEnabled"), locationEnabled)
        val host = activity?.activity
        if (locationEnabled != true || protection.hasCoarseLocation() || host == null) {
            result.success(protection.status())
            return
        }
        requestCoarseLocation(host, { result.success(protection.status()) }, { result.error(it, null, null) })
    }

    private fun requestCoarseLocation(host: Activity, onFinished: () -> Unit, onError: (String) -> Unit) {
        // Request approximate foreground location first. The guide offers app settings
        // for the separate "Allow all the time" grant on Android 10+.
        if (pendingLocationResult != null) return onError("location_request_pending")
        pendingLocationResult = onFinished
        try {
            host.requestPermissions(arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION), LOCATION_REQUEST)
        } catch (_: RuntimeException) {
            pendingLocationResult = null
            onError("location_request_failed")
        }
    }

    private fun finishLocationRequest() {
        val pending = pendingLocationResult ?: return
        pendingLocationResult = null
        protection.refresh()
        pending()
    }

    private fun openBackgroundProtectionSettings(): Boolean {
        val host = activity?.activity ?: return false
        return openLocationSettings(host, protection.status()["error"] == AndroidBackgroundProtection.LOCATION_DISABLED)
    }

    private fun openLocationSettings(host: Activity, locationDisabled: Boolean): Boolean {
        val intent = if (locationDisabled) {
            Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)
        } else Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${appContext.packageName}"))
        return runCatching { host.startActivity(intent) }.isSuccess
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray): Boolean {
        if (requestCode == LOCATION_REQUEST) {
            finishLocationRequest()
            return true
        }
        if (requestCode == CALENDAR_REQUEST) {
            finishCalendarRequest()
            return true
        }
        if (requestCode != STORAGE_REQUEST) return false
        finishStorageRequest()
        return true
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        val gen = ++listenGen
        val ready = boundController?.takeIf { it.isInitialProbeReady }
        if (ready != null) {
            attachSink(ready, events)
        } else {
            RuntimeController.withReady(appContext) { ctrl ->
                main.post {
                    if (engineAttached && gen == listenGen) {
                        bindController(ctrl)
                        attachSink(ctrl, events)
                    }
                }
            }
        }
    }

    private fun attachSink(ctrl: RuntimeController, events: EventChannel.EventSink) {
        sink?.let { ctrl.removeSink(it) }
        val s = RuntimeController.EventSink { events.success(it) }
        sink = s
        ctrl.addSink(s)
        events.success(mapOf("type" to "status", "status" to ctrl.statusSnapshot()))
    }

    override fun onCancel(arguments: Any?) {
        listenGen++
        sink?.let { boundController?.removeSink(it) }
        sink = null
    }

    companion object {
        private const val STORAGE_REQUEST = 0x5d5
        private const val LOCATION_REQUEST = 0x5d9
        private const val CALENDAR_REQUEST = 0x5da
        private const val ALL_FILES_REQUEST = 0x5db
    }
}
