package dsh.app.phone.background

import android.os.Bundle
import android.os.DeadObjectException
import android.os.RemoteException
import android.os.TransactionTooLargeException
import dsh.app.phone.selfcheck.TargetContract
import io.github.muntashirakon.adb.AdbStream
import java.io.IOException

/**
 * One live link to the privileged engine. Three implementations, one contract: the driver
 * sends a request Bundle and gets a response Bundle, never caring whether the engine is
 * reached over a Shizuku binder or an adb stream. Agent calls have priority over optional
 * preview polls on each live channel; [execute] blocks, [tryExecute] skips a busy channel.
 */
interface PrivilegedChannel {
    /** Slots this live link carries ([backgroundRequestLimit]); 0 once it is closed. No IPC here. */
    val backgroundLimit: Int
    fun execute(request: Bundle): Bundle = execute(request) {}
    /** Actual admission commits the original resource pin before any transport write. */
    fun execute(request: Bundle, beforeSend: () -> Unit): Bundle
    /** Releases only this owner on this peer; the caller must validate the scoped receipt. */
    fun releaseOwnedDisplay(owner: String): Bundle = execute(ownedDisplayRelease(owner))
    fun tryExecute(request: Bundle): Bundle? = null
    fun alive(): Boolean
    /** Positive evidence that this peer no longer holds displays. A lost transport alone cannot establish that. */
    val resourcesGone: Boolean get() = false
    /** A failed live peer can still settle its original owners. Not evidence that any display is gone. */
    val needsScopedCleanup: Boolean get() = false
    fun close()
}

private fun ownedDisplayRelease(owner: String): Bundle {
    require(TargetContract.validRun(owner))
    return Bundle().apply {
        putString(Proto.OP, Proto.OP_RELEASE)
        putString(Proto.OWNER, owner)
        putInt(Proto.RELEASE_RECEIPT, 1)
        putInt(Proto.OWNER_SCOPE_VERSION, 1)
    }
}

class ShizukuChannel(private val remote: IPrivilegedDisplay, private val peer: String?,
                     @Volatile private var supportedBackgroundLimit: Int,
                     private val isReleaseCurrent: (PrivilegedChannel) -> Boolean,
                     private val onLoss: (PrivilegedChannel, String) -> Unit) : PrivilegedChannel {
    private val binder = remote.asBinder()
    private val calls = PrivilegedCalls(if (peer == null) 1 else 3)
    override val backgroundLimit: Int get() = if (calls.alive()) supportedBackgroundLimit else 0
    private val ids = java.util.concurrent.atomic.AtomicLong(1)
    override fun execute(request: Bundle, beforeSend: () -> Unit): Bundle =
        calls.execute(MuxProtocol.global(request), beforeSend, { MuxProtocol.destroyed(request, it) }) { exchange(request) }
    override fun releaseOwnedDisplay(owner: String): Bundle {
        val request = ownedDisplayRelease(owner)
        return calls.release { retired ->
            // Check the original binding outside the call gate: retirement holds the binding lock
            // while it seals this gate. A newer server or revoked grant cannot authorize a retry.
            if (retired && (!binder.isBinderAlive || !isReleaseCurrent(this) || !calls.releaseOnly())) {
                close()
                throw IOException("deviceUnavailable")
            }
            exchange(request)
        }
    }
    override fun tryExecute(request: Bundle): Bundle? = calls.tryPreview { exchange(request) }
    override fun alive(): Boolean = calls.alive() && runCatching { binder.pingBinder() }.getOrDefault(false)
    override val resourcesGone: Boolean get() = calls.destroyConfirmed || !binder.isBinderAlive
    override val needsScopedCleanup: Boolean get() = calls.releaseOnly() && binder.isBinderAlive
    override fun close() { calls.retire() }
    private fun exchange(request: Bundle): Bundle = try {
        val response = if (peer == null) remote.execute(request) else {
            val id = ids.getAndIncrement()
            if (id <= 0 || id == Long.MAX_VALUE) throw IOException("identityChanged")
            val response = MuxProtocol.unwrap(remote.execute(MuxProtocol.request(request, peer, id)), peer)
            if (response.id != id) throw IOException("identityChanged")
            response.value
        }
        if (request.get(Proto.OP) == Proto.OP_PROBE)
            supportedBackgroundLimit = backgroundRequestLimit(response.get(Proto.OK), peer != null)
        response
    } catch (error: Exception) {
        val reason = when {
            error is TransactionTooLargeException -> "transactionTooLarge"
            error is InterruptedException -> "interrupted"
            error is IOException && error.message == "identityChanged" -> "identityChanged"
            else -> shizukuFailure("exchangeFailed", error)
        }
        // Binder can reject a transaction without killing the peer. Never replay the action;
        // a still-current mux peer can answer its original owner's idempotent release instead.
        if (peer != null && binder.isBinderAlive && !MuxProtocol.global(request) &&
            error is RemoteException && error !is DeadObjectException &&
            reason in setOf("transactionTooLarge", "exchangeFailed")) calls.retireForRelease()
        else close()
        runCatching { onLoss(this, reason) }
        throw error
    }
}

/** Same candidate owns its streams from plain PROBE through the complete mux handshake. */
class AdbChannel(private val stream: AdbStream) : PrivilegedChannel {
    private val setup = Any()
    @Volatile private var calls = PrivilegedCalls()
    @Volatile private var peer: String? = null
    private var closed = false
    @Volatile private var supportedBackgroundLimit = 0
    override val backgroundLimit: Int get() = if (calls.alive()) supportedBackgroundLimit else 0
    private val session = AdbFramedSession(stream.openInputStream(), stream.openOutputStream(),
        transportAlive = { !stream.isClosed }, closeTransport = { stream.close() })

    internal fun negotiate(probe: Bundle) {
        val expected = MuxProtocol.peer(probe)
        if (expected != null) {
            val ack = execute(MuxProtocol.optIn(expected))
            MuxProtocol.acknowledge(ack, expected)
        }
        val limit = backgroundRequestLimit(probe.get(Proto.OK), expected != null)
        synchronized(setup) {
            check(!closed)
            if (expected != null) {
                val admitted = PrivilegedCalls(3)
                calls = admitted
                peer = expected
                session.installMux(expected, admitted::retire)
            }
            supportedBackgroundLimit = limit
        }
    }
    override fun execute(request: Bundle, beforeSend: () -> Unit): Bundle =
        calls.execute(MuxProtocol.global(request), beforeSend, { MuxProtocol.destroyed(request, it) }) { exchange(request) }
    override fun tryExecute(request: Bundle): Bundle? = calls.tryPreview { exchange(request) }
    private fun exchange(request: Bundle): Bundle = try {
        val expected = peer
        val response = if (expected != null) session.exchangeMux(request, expected)
        else session.exchange(Bundles.marshal(request))?.let(Bundles::unmarshal) ?: throw java.io.IOException("deviceUnavailable")
        if (request.get(Proto.OP) == Proto.OP_PROBE)
            supportedBackgroundLimit = backgroundRequestLimit(response.get(Proto.OK), expected != null)
        response
    } catch (error: Exception) {
        close()
        Bundle().apply { putBoolean(Proto.OK, false); putString(Proto.ERROR, "deviceUnavailable") }
    }
    override val resourcesGone: Boolean get() = calls.destroyConfirmed
    override fun alive(): Boolean = calls.alive() && session.alive()
    override fun close() {
        synchronized(setup) { if (closed) return; closed = true; calls.retire() }
        session.close()
    }
}

/**
 * Slots one connected link can carry: the multiplexed protocol carries three, a plain one one.
 * Optional PROBE fields never zero this: the service is this same APK (the starters refuse
 * another revision), and a device that cannot do something fails the real operation instead.
 */
internal fun backgroundRequestLimit(ok: Any?, multiplexed: Boolean): Int =
    if (ok != true) 0 else if (multiplexed) 3 else 1
