// SPDX-FileCopyrightText: 2026 CikeSeven
// SPDX-License-Identifier: MIT
// See THIRD_PARTY_NOTICES.md.
// Shizuku binding, permission and status, through the Shizuku API (dev.rikka.shizuku).
package dsh.app.phone.background

import dsh.app.i18n.AppStrings
import dsh.app.R
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.os.DeadObjectException
import android.os.Handler
import android.os.Bundle
import android.os.Looper
import java.util.concurrent.TimeUnit
import rikka.shizuku.Shizuku
import rikka.sui.Sui

class ShizukuStarter(
    private val context: Context,
    private val onAccessChanged: () -> Unit,
    private val onLoss: (PrivilegedChannel, String) -> Unit,
    private val onChanged: () -> Unit,
) {
    companion object {
        const val PACKAGE = "moe.shizuku.privileged.api"
        private const val PERMISSION_REQUEST_CODE = 4601

        /** 自动恢复无障碍's request, told apart from 不打扰模式's. */
        private const val GRANT_REQUEST_CODE = 4602
    }

    private val main = Handler(Looper.getMainLooper())
    @Volatile var connectReasonCode: String? = null
        private set
    private val guard = Any()
    private var binding: ShizukuBinding? = null
    private var listenersAdded = false

    @Suppress("DEPRECATION")
    private val args by lazy {
        val version = context.packageManager.getPackageInfo(context.packageName, 0).versionCode
        Shizuku.UserServiceArgs(ComponentName(context, PrivilegedDisplayService::class.java))
            .tag("dsh.vdisplay").processNameSuffix("vdisplay").version(version).daemon(false)
    }

    private fun appInstalled(): Boolean =
        runCatching { context.packageManager.getApplicationInfo(PACKAGE, 0); true }.getOrDefault(false)

    fun running(): Boolean = runCatching { Shizuku.pingBinder() }.getOrDefault(false)

    private fun permitted() = runCatching {
        Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED
    }.getOrDefault(false)

    // ShizukuProvider has already run Sui.init() before the Activity; isSui() only reads its result.
    fun status(): ShizukuStatus {
        val isRunning = running()
        val isGranted = isRunning && permitted()
        return ShizukuStatus.fromFacts(appInstalled(), Sui.isSui(), isRunning, isGranted)
    }

    /** A one-line reason when not ready, else null. */
    fun reason(status: ShizukuStatus = status()): String? {
        val sui = status.provider == ShizukuStatus.SUI
        return when {
            !status.installed -> AppStrings.get(context, R.string.background_shizuku_missing)
            !status.running -> AppStrings.get(context,
                if (sui) R.string.background_sui_stopped else R.string.background_shizuku_stopped)
            !status.granted -> AppStrings.get(context,
                if (sui) R.string.background_sui_permission else R.string.background_shizuku_permission)
            else -> null
        }
    }

    private fun serverChanged() {
        synchronized(guard) { binding }?.serverChanged()
        onAccessChanged()
        onChanged()
    }

    @Synchronized fun ensureListeners() {
        if (listenersAdded) return
        runCatching {
            Shizuku.addBinderReceivedListener { serverChanged() }
            Shizuku.addBinderDeadListener { serverChanged() }
            Shizuku.addRequestPermissionResultListener { _, _ -> onAccessChanged(); onChanged() }
            listenersAdded = true
            onChanged()
        }
    }

    fun requestPermission(): Boolean {
        if (!running()) return false
        return runCatching { Shizuku.requestPermission(PERMISSION_REQUEST_CODE); true }.getOrDefault(false)
    }

    /** Asks for the permission; [then] runs (main thread) once the person allows it. */
    fun requestPermission(then: () -> Unit): Boolean {
        if (!running()) return false
        val listener = object : Shizuku.OnRequestPermissionResultListener {
            override fun onRequestPermissionResult(requestCode: Int, grantResult: Int) {
                if (requestCode != GRANT_REQUEST_CODE) return
                Shizuku.removeRequestPermissionResultListener(this)
                onChanged()
                if (grantResult == PackageManager.PERMISSION_GRANTED) then()
            }
        }
        return runCatching {
            Shizuku.addRequestPermissionResultListener(listener)
            Shizuku.requestPermission(GRANT_REQUEST_CODE)
            true
        }.getOrElse {
            Shizuku.removeRequestPermissionResultListener(listener)
            false
        }
    }

    internal fun isPublished(expected: PrivilegedChannel): Boolean = synchronized(guard) {
        binding?.let { it.channel === expected && !it.working && it.sameServer() } == true
    }

    private fun failed(code: String): PrivilegedChannel? {
        connectReasonCode = code
        return null
    }

    /** Only the waiter is timed out; a tag stays reserved until physical cleanup finishes. */
    fun connect(
        whenAvailable: (() -> Unit)? = null,
        settingsActive: (() -> Boolean)? = null,
        mayStart: () -> Boolean = { true },
    ): PrivilegedChannel? {
        if (Looper.myLooper() == main.looper) return failed("mainThread")
        if (!mayStart()) return failed("cancelled")
        val server = Shizuku.getBinder() ?: return failed("serviceUnavailable")
        if (!running()) return failed("serviceUnavailable")
        if (!permitted()) return failed("permissionDenied")

        // Never hold the lifecycle monitor across pingBinder; a disconnect can race the ping.
        val cached = synchronized(guard) { binding?.channel }
        val alive = cached?.alive() == true
        val previous = synchronized(guard) {
            if (!mayStart()) return failed("cancelled")
            if (server !== Shizuku.getBinder()) return failed("binderDied")
            binding?.let {
                if (it.working || it.channel !== cached) {
                    if (whenAvailable != null) it.whenAvailable = whenAvailable
                    return failed("bindingBusy")
                }
                if (alive && it.sameServer()) {
                    connectReasonCode = null
                    return cached
                }
                retire(it)
            }
        }
        try {
            previous?.await(15, TimeUnit.SECONDS)?.let { return failed(it) }
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
            return failed("interrupted")
        }
        if (!mayStart() || settingsActive?.invoke() == false) return failed("cancelled")
        if (previous != null || settingsActive != null) {
            if (!running()) return failed("serviceUnavailable")
            if (!permitted()) return failed("permissionDenied")
        }
        val owner = synchronized(guard) {
            if (!mayStart()) return failed("cancelled")
            if (server !== Shizuku.getBinder()) return failed("binderDied")
            binding?.let {
                if (whenAvailable != null) it.whenAvailable = whenAvailable
                return failed("bindingBusy")
            }
            ShizukuBinding(guard, server, Shizuku::getBinder, mayStart, ::lost).also { binding = it }
        }
        try {
            if (!main.post {
                if (owner.begin()) runCatching { Shizuku.bindUserService(args, owner) }
                    .onFailure { synchronized(guard) { owner.close(shizukuFailure("bindFailed", it)) } }
            }) return failed("bindDispatchFailed")
            if (!owner.await()) return failed("bindTimeout")
            val binder = synchronized(guard) {
                owner.blocked()?.let { return failed(it) }
                owner.service ?: return failed("noBinder")
            }
            val remote = IPrivilegedDisplay.Stub.asInterface(binder) ?: return failed("noBinder")
            val candidate = negotiate(remote, owner) ?: return null
            val active = settingsActive?.invoke() != false
            return synchronized(guard) {
                val failure = if (active) owner.blocked() else "cancelled"
                if (failure != null) {
                    candidate.close()
                    return failed(failure)
                }
                connectReasonCode = null
                candidate.also { owner.channel = it }
            }
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
            return failed("interrupted")
        } finally {
            val available = synchronized(guard) {
                owner.working = false
                if (owner.channel == null) { retire(owner); null }
                else owner.whenAvailable.also { owner.whenAvailable = null }
            }
            available?.invoke()
            onChanged()
        }
    }

    private fun negotiate(remote: IPrivilegedDisplay, owner: ShizukuBinding): PrivilegedChannel? {
        val probe = try {
            remote.execute(Bundle().apply { putString(Proto.OP, Proto.OP_PROBE) })
        } catch (e: Exception) { return failed(shizukuFailure("probeFailed", e)) }
        if (!probe.getBoolean(Proto.OK)) return failed("probeRejected")
        if (probe.getString("revision") != Proto.REVISION) return failed("protocolMismatch")
        return try {
            val peer = MuxProtocol.peer(probe)
            peer?.let { MuxProtocol.acknowledge(remote.execute(MuxProtocol.optIn(it)), it) }
            ShizukuChannel(remote, peer, backgroundRequestLimit(probe.get(Proto.OK), peer != null),
                isReleaseCurrent = { link -> isPublished(link) && permitted() && isPublished(link) }) { failed, reason ->
                if (owner.claimExchangeLoss(failed)) onLoss(failed, reason)
            }
        } catch (e: Exception) { failed(shizukuFailure("muxFailed", e)) }
    }

    fun cancelUnwantedPending() {
        synchronized(guard) { binding?.takeIf { it.working && !it.mayStart() }?.let(::retire) }
    }

    fun disconnectIfCurrent(expected: PrivilegedChannel?) {
        if (expected != null) synchronized(guard) { binding?.takeIf { it.channel === expected }?.let(::retire) }
    }

    fun disconnect() {
        synchronized(guard) { binding?.let(::retire) }
    }

    private fun lost(owner: ShizukuBinding, peer: PrivilegedChannel?, code: String) {
        synchronized(guard) {
            if (binding !== owner) return
            retire(owner)
        }
        if (peer != null) onLoss(peer, code)
        onChanged()
    }

    // Caller holds guard. Never reuse the tag while a worker or physical unbind is pending.
    private fun retire(owner: ShizukuBinding): ShizukuCleanup? {
        owner.close()
        if (owner.working) return null
        owner.cleanup?.let { return it }
        val cleanup = ShizukuCleanup().also { owner.cleanup = it }
        if (!main.post {
            if (!synchronized(guard) { binding === owner && owner.cleanup === cleanup }) return@post
            val retired = owner.retireService(
                detach = { Shizuku.unbindUserService(args, owner, false) },
                remove = { Shizuku.unbindUserService(args, owner, true) },
            )
            val dying = retired.awaitDeath
            if (dying == null) {
                completeRetirement(owner, cleanup, retired.failure)
            } else {
                try {
                    dying.linkToDeath({ main.post { completeRetirement(owner, cleanup, null) } }, 0)
                } catch (_: Exception) {
                    completeRetirement(owner, cleanup, "unbindFailed".takeIf { dying.isBinderAlive })
                }
            }
        }) {
            owner.cleanup = null
            cleanup.complete("unbindDispatchFailed")
        }
        return cleanup
    }

    private fun completeRetirement(owner: ShizukuBinding, cleanup: ShizukuCleanup, failure: String?) {
        val available = synchronized(guard) {
            if (binding !== owner || owner.cleanup !== cleanup) return
            owner.cleanup = null
            if (failure == null) binding = null
            cleanup.complete(failure)
            if (failure == null) owner.whenAvailable.also { owner.whenAvailable = null } else null
        }
        available?.invoke()
        onChanged()
    }
}

// The Shizuku API wraps RemoteException; direct calls to our Binder do not.
internal fun shizukuFailure(stage: String, error: Throwable): String = when {
    error is DeadObjectException || error.cause is DeadObjectException -> "binderDied"
    error is SecurityException || error.cause is SecurityException -> "serviceRejected"
    else -> stage
}
