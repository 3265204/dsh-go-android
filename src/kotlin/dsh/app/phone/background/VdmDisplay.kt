// SPDX-FileCopyrightText: MAA-Meow authors and contributors
// SPDX-License-Identifier: AGPL-3.0
// Portions adapted from MAA-Meow's VirtualDisplayManager.kt and VdmDisplayController.kt.
// See THIRD_PARTY_NOTICES.md.

package dsh.app.phone.background

import dsh.app.phone.PhoneDiagnosticsLog
import android.content.AttributionSource
import android.content.Context
import android.content.ContextWrapper
import android.content.pm.PackageManager
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.os.Build
import android.os.IBinder
import android.os.Process
import android.os.SystemClock
import android.system.Os
import android.util.Log
import android.view.Display
import android.view.Surface
import java.io.File
import java.util.Locale
import java.util.concurrent.Executor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

/**
 * A display owned by an Android 14+ VirtualDevice. Releasing the display destroys the tasks on
 * it; closing the device drops its independent display group as well. One instance belongs to
 * one [PrivilegedDisplayCore], matching the core's one-display-per-task ownership.
 */
internal class VdmDisplay internal constructor(
    val display: VirtualDisplay,
    private val device: Any,
    /** Actual tier accepted by Android. A fallback display can still follow the phone's lock. */
    val independentLock: Boolean,
    val independentFocus: Boolean,
) : AutoCloseable {
    private val closed = AtomicBoolean(false)

    override fun close() {
        if (!closed.compareAndSet(false, true)) return
        runCatching { display.setSurface(null) }
        runCatching { display.release() }
        runCatching { device.javaClass.getMethod("close").invoke(device) }
        VdmBridge.sessionClosed()
    }
}

/**
 * The VirtualDeviceManager path used by MaaMeow, without bringing in MaaFramework.
 *
 * The companion association is made for the shell package because VDM only permits a shell-uid
 * process here. An association is kept while the privileged process lives and reused for every
 * task display; shutdown() removes it when the host is explicitly destroyed.
 */
internal object VdmBridge {
    private const val TAG = "DshVdm"
    private const val SHELL_PACKAGE = "com.android.shell"
    private const val USER_ID = 0
    private const val STREAMING_PROFILE = "android.app.role.COMPANION_DEVICE_APP_STREAMING"
    private const val ASSOCIATION_TIMEOUT_MS = 8_000L
    private const val DISPLAY_TIMEOUT_MS = 1_000L
    private const val COMMAND_TIMEOUT_MS = 5_000L

    private const val FLAG_SUPPORTS_TOUCH = 1 shl 6
    private const val FLAG_DESTROY_CONTENT_ON_REMOVAL = 1 shl 8
    private const val FLAG_TRUSTED = 1 shl 10
    private const val FLAG_TOUCH_FEEDBACK_DISABLED = 1 shl 13
    private const val FLAG_OWN_FOCUS = 1 shl 14
    private const val FLAG_STEAL_TOP_FOCUS_DISABLED = 1 shl 16
    // Match the legacy task display. Android omits private virtual displays from the
    // interactive window list. OWN_CONTENT_ONLY prevents mirroring the phone when empty.
    private const val BASE_FLAGS =
        DisplayManager.VIRTUAL_DISPLAY_FLAG_PUBLIC or DisplayManager.VIRTUAL_DISPLAY_FLAG_OWN_CONTENT_ONLY or
            FLAG_SUPPORTS_TOUCH or FLAG_DESTROY_CONTENT_ON_REMOVAL or FLAG_TOUCH_FEEDBACK_DISABLED
    private const val TRUSTED_FLAGS = FLAG_TRUSTED or FLAG_OWN_FOCUS or FLAG_STEAL_TOP_FOCUS_DISABLED

    private data class Tier(val alwaysUnlocked: Boolean, val trusted: Boolean) {
        val flags: Int get() = BASE_FLAGS or if (trusted) TRUSTED_FLAGS else 0
    }

    private data class Association(val id: Int, val profile: String?)

    /** Prefer a lock-screen-capable trusted device; degrade when the shell lacks the grant. */
    private val tiers = listOf(
        Tier(alwaysUnlocked = true, trusted = true),
        Tier(alwaysUnlocked = true, trusted = false),
        Tier(alwaysUnlocked = false, trusted = true),
        Tier(alwaysUnlocked = false, trusted = false),
    )

    private val lock = Any()
    private var activeSessions = 0
    private var manager: Any? = null

    private val address: String by lazy {
        val hash = 31 * Proto.APP_PACKAGE.hashCode() + USER_ID
        String.format(
            Locale.ROOT,
            "02:4D:41:%02X:%02X:%02X",
            hash ushr 16 and 0xff,
            hash ushr 8 and 0xff,
            hash and 0xff,
        )
    }

    fun create(context: Context, width: Int, height: Int, dpi: Int, surface: Surface): VdmDisplay? {
        if (!available()) return null
        synchronized(lock) {
            try {
                val virtualManager = manager(context)
                val associationId = ensureAssociation()
                val session = open(virtualManager, associationId, width, height, dpi, surface)
                val display = session.display
                activeSessions++
                Log.i(TAG, "VDM display ${display.display.displayId} ready (${width}x$height@$dpi)")
                PhoneDiagnosticsLog.event("vdm.create.ok", linkedMapOf(
                    "displayId" to display.display.displayId, "width" to width, "height" to height))
                return session
            } catch (failure: Throwable) {
                Log.w(TAG, "VDM unavailable, falling back to legacy display: ${failure.message}")
                PhoneDiagnosticsLog.event("vdm.create.fail", linkedMapOf(
                    "error" to failure.javaClass.name, "message" to failure.message))
                if (activeSessions == 0) runCatching { removeAssociation() }
                return null
            }
        }
    }

    fun sessionClosed() = synchronized(lock) {
        activeSessions = (activeSessions - 1).coerceAtLeast(0)
    }

    /** Host shutdown: drop the companion record only after every VDM display is gone. */
    fun shutdown() = synchronized(lock) {
        if (activeSessions != 0) return
        runCatching { removeAssociation() }.onFailure { Log.w(TAG, "remove association: ${it.message}") }
        manager = null
    }

    private fun available(): Boolean =
        Build.VERSION.SDK_INT >= 34 &&
            Process.myUid() == Process.SHELL_UID &&
            Os.geteuid() == Process.SHELL_UID &&
            hasService("companiondevice") &&
            hasService("virtualdevice")

    private fun manager(context: Context): Any {
        manager?.let { return it }
        val service = getService(
            "virtualdevice",
            "android.companion.virtual.IVirtualDeviceManager",
        )
        val stubType = Class.forName("android.companion.virtual.IVirtualDeviceManager")
        val wrapperType = Class.forName("android.companion.virtual.VirtualDeviceManager")
        val constructor = wrapperType.getDeclaredConstructor(stubType, Context::class.java)
        constructor.isAccessible = true
        val shellContext = ShellContext(context)
        val created = constructor.newInstance(service, shellContext)
        manager = created
        return created
    }

    private fun open(
        virtualManager: Any,
        associationId: Int,
        width: Int,
        height: Int,
        dpi: Int,
        surface: Surface,
    ): VdmDisplay {
        var last: Throwable? = null
        for (tier in tiers) {
            var device: Any? = null
            var display: VirtualDisplay? = null
            try {
                val paramsType = Class.forName("android.companion.virtual.VirtualDeviceParams")
                val builderType = Class.forName("android.companion.virtual.VirtualDeviceParams\$Builder")
                val builder = builderType.getConstructor().newInstance()
                if (tier.alwaysUnlocked) {
                    builderType.getMethod("setLockState", Int::class.javaPrimitiveType).invoke(builder, 1)
                }
                val params = builderType.getMethod("build").invoke(builder)
                device = virtualManager.javaClass
                    .getMethod("createVirtualDevice", Int::class.javaPrimitiveType, paramsType)
                    .invoke(virtualManager, associationId, params)
                    ?: error("VDM returned no virtual device")
                display = createDisplay(device, width, height, dpi, surface, tier.flags)
                awaitDisplayReady(display)
                return VdmDisplay(display, device, tier.alwaysUnlocked, tier.trusted)
            } catch (failure: Throwable) {
                last = failure
                runCatching { display?.let { it.setSurface(null); it.release() } }
                runCatching { device?.javaClass?.getMethod("close")?.invoke(device) }
            }
        }
        throw last ?: IllegalStateException("VDM has no usable tier")
    }

    private fun createDisplay(
        device: Any,
        width: Int,
        height: Int,
        dpi: Int,
        surface: Surface,
        flags: Int,
    ): VirtualDisplay {
        val configType = Class.forName("android.hardware.display.VirtualDisplayConfig")
        val builderType = Class.forName("android.hardware.display.VirtualDisplayConfig\$Builder")
        val builder = builderType.getConstructor(
            String::class.java,
            Int::class.javaPrimitiveType,
            Int::class.javaPrimitiveType,
            Int::class.javaPrimitiveType,
        ).newInstance("dsh-background", width, height, dpi)
        builderType.getMethod("setSurface", Surface::class.java).invoke(builder, surface)
        builderType.getMethod("setFlags", Int::class.javaPrimitiveType).invoke(builder, flags)
        val config = builderType.getMethod("build").invoke(builder)
        val method = device.javaClass.getMethod(
            "createVirtualDisplay",
            configType,
            Executor::class.java,
            VirtualDisplay.Callback::class.java,
        )
        method.isAccessible = true
        return method.invoke(device, config, null, null) as? VirtualDisplay
            ?: error("VDM returned no display")
    }

    private fun awaitDisplayReady(display: VirtualDisplay) {
        val hardware = display.display
        val deadline = SystemClock.uptimeMillis() + DISPLAY_TIMEOUT_MS
        do {
            if (hardware.isValid && hardware.displayId > Display.DEFAULT_DISPLAY &&
                hardware.state == Display.STATE_ON) return
            SystemClock.sleep(20L)
        } while (SystemClock.uptimeMillis() < deadline)
        error("VDM display not ready: id=${hardware.displayId}, state=${hardware.state}")
    }

    private fun ensureAssociation(): Int {
        findAssociation()?.let { existing ->
            if (!(Build.VERSION.SDK_INT >= 35 && existing.profile != STREAMING_PROFILE)) return existing.id
            removeAssociation()
        }
        val command = buildString {
            append("cmd companiondevice associate $USER_ID $SHELL_PACKAGE $address")
            if (Build.VERSION.SDK_INT >= 35) append(" $STREAMING_PROFILE false")
        }
        check(shellExec(command) == 0) { "companiondevice associate failed" }
        return awaitAssociation()?.id ?: error("companion association was not created")
    }

    private fun findAssociation(): Association? {
        val service = getService("companiondevice", "android.companion.ICompanionDeviceManager")
        val list = service.javaClass
            .getMethod("getAssociations", String::class.java, Int::class.javaPrimitiveType)
            .invoke(service, SHELL_PACKAGE, USER_ID) as? List<*> ?: return null
        for (item in list) {
            if (item == null) continue
            val mac = runCatching {
                item.javaClass.getMethod("getDeviceMacAddress").invoke(item)?.toString()
            }.getOrNull()
            if (!address.equals(mac, ignoreCase = true)) continue
            val id = runCatching { item.javaClass.getMethod("getId").invoke(item) as? Int }.getOrNull() ?: continue
            val profile = runCatching {
                item.javaClass.getMethod("getDeviceProfile").invoke(item) as? String
            }.getOrNull()
            return Association(id, profile)
        }
        return null
    }

    private fun awaitAssociation(): Association? {
        val deadline = SystemClock.uptimeMillis() + ASSOCIATION_TIMEOUT_MS
        do {
            findAssociation()?.let { return it }
            SystemClock.sleep(100L)
        } while (SystemClock.uptimeMillis() < deadline)
        return findAssociation()
    }

    private fun removeAssociation() {
        if (findAssociation() == null) return
        check(shellExec("cmd companiondevice disassociate $USER_ID $SHELL_PACKAGE $address") == 0) {
            "companiondevice disassociate failed"
        }
        check(awaitAssociationRemoval()) { "companion association was not removed" }
    }

    private fun awaitAssociationRemoval(): Boolean {
        val deadline = SystemClock.uptimeMillis() + ASSOCIATION_TIMEOUT_MS
        do {
            if (findAssociation() == null) return true
            SystemClock.sleep(100L)
        } while (SystemClock.uptimeMillis() < deadline)
        return findAssociation() == null
    }

    private fun shellExec(command: String): Int {
        val process = ProcessBuilder("sh", "-c", command)
            .redirectInput(File("/dev/null"))
            .redirectOutput(File("/dev/null"))
            .redirectError(File("/dev/null"))
            .start()
        try {
            if (!process.waitFor(COMMAND_TIMEOUT_MS, TimeUnit.MILLISECONDS)) {
                process.destroyForcibly()
                return -1
            }
            return process.exitValue()
        } finally {
            if (process.isAlive) process.destroyForcibly()
        }
    }

    private fun hasService(name: String): Boolean = runCatching {
        serviceManager().getMethod("getService", String::class.java).invoke(null, name) != null
    }.getOrDefault(false)

    private fun getService(name: String, stubName: String): Any {
        val binder = serviceManager().getMethod("getService", String::class.java)
            .invoke(null, name) as? IBinder ?: error("$name service unavailable")
        return Class.forName("$stubName\$Stub")
            .getMethod("asInterface", IBinder::class.java)
            .invoke(null, binder) ?: error("$name interface unavailable")
    }

    private fun serviceManager(): Class<*> = Class.forName("android.os.ServiceManager")

    /** A shell-package context for the hidden VirtualDeviceManager constructor. */
    private class ShellContext(base: Context) : ContextWrapper(base) {
        override fun getPackageName(): String = SHELL_PACKAGE
        override fun getOpPackageName(): String = SHELL_PACKAGE
        override fun getApplicationContext(): Context = this
        override fun getAttributionSource(): AttributionSource =
            AttributionSource.Builder(Process.SHELL_UID).setPackageName(SHELL_PACKAGE).build()
        override fun checkCallingPermission(permission: String): Int = PackageManager.PERMISSION_GRANTED
    }
}
