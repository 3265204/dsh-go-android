// SPDX-FileCopyrightText: 2026 CikeSeven
// SPDX-License-Identifier: MIT
// See THIRD_PARTY_NOTICES.md.
package dsh.app.phone.background

import android.content.ComponentName
import android.content.ServiceConnection
import android.os.IBinder
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/** One SDK server and one UserService request. A retired listener can never publish a later binder. */
internal class ShizukuBinding(
    private val guard: Any,
    private val server: IBinder,
    private val currentServer: () -> IBinder?,
    val mayStart: () -> Boolean,
    private val onLost: (ShizukuBinding, PrivilegedChannel?, String) -> Unit,
) : ServiceConnection {
    private val ready = CountDownLatch(1)
    private var failure: String? = null
    private var lossReported = false
    private var sdkDisconnected = false
    private var detached = false
    private var removeAccepted = false
    var service: IBinder? = null
        private set
    var issued = false
        private set
    var working = true
    var cleanup: ShizukuCleanup? = null
    var whenAvailable: (() -> Unit)? = null
    var channel: PrivilegedChannel? = null

    // Under the starter's guard. isBinderAlive is local, unlike pingBinder.
    fun sameServer() = currentServer() === server && server.isBinderAlive
    fun blocked(): String? = when {
        !mayStart() -> "cancelled"
        failure != null -> failure
        !sameServer() || service?.isBinderAlive == false -> "binderDied"
        else -> null
    }

    fun begin(): Boolean = synchronized(guard) {
        blocked()?.let { close(it); return false }
        issued = true
        true
    }

    fun await(): Boolean = ready.await(15, TimeUnit.SECONDS)

    // The latch also wakes a cancelled worker. Interrupting it on remote death would consume its retry.
    fun close(reason: String = "cancelled") {
        if (failure == null) failure = reason
        channel?.close()
        channel = null
        ready.countDown()
    }

    // SDK death and receipt notifications can be posted after a replacement is already live.
    fun serverChanged() = lost(onlyIfReplaced = true)

    override fun onServiceConnected(name: ComponentName?, binder: IBinder?) {
        synchronized(guard) {
            if (failure != null || !issued || service != null) return
            if (binder == null) close("noBinder") else {
                service = binder
                ready.countDown()
            }
        }
    }

    override fun onNullBinding(name: ComponentName?) = onServiceConnected(name, null)
    override fun onBindingDied(name: ComponentName?) = lost()
    override fun onServiceDisconnected(name: ComponentName?) = lost(sdkEvictsCallback = true)

    /** Runs on the SDK's main queue after any onServiceDisconnected callback has returned. */
    fun retireService(detach: () -> Unit, remove: () -> Unit): ShizukuRetirement {
        if (!issued) return ShizukuRetirement()
        val (oldService, sdkEvicted) = synchronized(guard) { service to sdkDisconnected }
        // API 13.1.5 evicts its per-tag callback immediately after reporting death.
        // Do not call unbind(false) on that path: it would create a new cache entry.
        detached = detached || sdkEvicted
        if (!server.isBinderAlive && oldService?.isBinderAlive != true && currentServer()?.isBinderAlive == true) {
            if (!detached) detached = runCatching(detach).isSuccess
            return ShizukuRetirement(failure = if (detached) null else "unbindFailed")
        }
        if (!detached && sameServer()) detached = runCatching(detach).isSuccess
        if (detached && oldService?.isBinderAlive == false) return ShizukuRetirement()
        if (!removeAccepted && sameServer()) removeAccepted = runCatching(remove).isSuccess
        if (detached && oldService?.isBinderAlive == false) return ShizukuRetirement()
        if (!detached || !removeAccepted) return ShizukuRetirement(failure = "unbindFailed")
        // The manager's destroy is one-way. Retain this exact tag reservation until
        // an observed peer actually dies, even after the manager accepted removal.
        return ShizukuRetirement(awaitDeath = oldService?.takeIf { it.isBinderAlive })
    }

    // A failed exchange and an SDK disconnect can race. Report the current peer exactly once;
    // the SDK path must still retire its own binding even if the exchange won.
    fun claimExchangeLoss(peer: PrivilegedChannel): Boolean = synchronized(guard) {
        if (failure != null || channel !== peer || lossReported) false
        else { lossReported = true; true }
    }

    private fun lost(onlyIfReplaced: Boolean = false, sdkEvictsCallback: Boolean = false) {
        val peer = synchronized(guard) {
            if (onlyIfReplaced && sameServer()) return
            if (sdkEvictsCallback) {
                if (!issued || sdkDisconnected) return
                sdkDisconnected = true
            }
            if (failure != null) {
                // A death receipt can finish retirement after an earlier unbind failed.
                if (!sdkEvictsCallback || working || cleanup != null) return
                return@synchronized null
            }
            val current = channel.takeUnless { lossReported }
            close("binderDied")
            current
        }
        onLost(this, peer, if (onlyIfReplaced) "serverChanged" else "serviceDisconnected")
    }
}

internal data class ShizukuRetirement(val failure: String? = null, val awaitDeath: IBinder? = null)

/** Completion belongs to one cleanup attempt, never to a later bind using the same tag. */
internal class ShizukuCleanup {
    private val done = CountDownLatch(1)
    private var failure: String? = null

    fun complete(reasonCode: String?) {
        failure = reasonCode
        done.countDown()
    }

    fun await(timeout: Long, unit: TimeUnit): String? =
        if (done.await(timeout, unit)) failure else "unbindTimeout"
}

internal fun shizukuUnbind(detach: () -> Unit, remove: () -> Unit): String? {
    // API 13.1.5 recreates a missing local connection on detach; failed removal remains retryable.
    val detached = runCatching(detach).isSuccess
    val removed = runCatching(remove).isSuccess
    return if (detached && removed) null else "unbindFailed"
}
