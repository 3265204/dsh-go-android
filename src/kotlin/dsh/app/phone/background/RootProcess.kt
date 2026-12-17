package dsh.app.phone.background

import android.os.Bundle
import java.io.Closeable
import java.io.IOException
import java.util.concurrent.Callable
import java.util.concurrent.CancellationException
import java.util.concurrent.Executors
import java.util.concurrent.Future
import java.util.concurrent.TimeUnit
import java.util.concurrent.TimeoutException
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread

/** A root child on private pipes. Only fixed reason codes leave it, never what su printed. */
internal class RootProcess private constructor(private val process: Process) : Closeable {
    private val closed = AtomicBoolean(false)
    private val io = Executors.newSingleThreadExecutor { task -> Thread(task, "dsh-root-pipe").apply { isDaemon = true } }
    private var synced = false
    private val guard = Any()
    private var pending: Future<*>? = null
    @Volatile private var mux: FramedMuxSession<Bundle>? = null

    val deadlineExpired: Boolean get() = mux?.deadlineExpired == true

    fun installMux(peer: String, retired: () -> Unit) = synchronized(guard) {
        check(!closed.get() && synced && mux == null && pending == null)
        io.shutdown() // The mux now owns the pipes. Do not keep an idle handshake worker.
        FramedMuxSession(process.inputStream, process.outputStream,
            { MuxProtocol.unwrap(Bundles.unmarshal(it), peer) },
            {
                if (!closed.get()) try { retired() } finally { close() }
            }, FramedMuxSession.REQUEST_DEADLINE_MS).also { mux = it; it.start() }
    }

    fun exchangeMux(request: Bundle, peer: String): Bundle =
        checkNotNull(mux).exchange { id -> Bundles.marshal(MuxProtocol.request(request, peer, id)) }

    init {
        // su and the manager write here too (authorization prompts included): drain it so the
        // pipe never fills, keep nothing.
        thread(isDaemon = true, name = "dsh-root-stderr") {
            runCatching { val buffer = ByteArray(4096); while (process.errorStream.read(buffer) >= 0) { } }
        }
    }

    fun alive(): Boolean = !closed.get() && process.isAlive

    fun exchange(request: ByteArray, timeoutMs: Long): ByteArray = bounded(timeoutMs) {
        if (!synced) {
            if (!Frames.syncToMagic(process.inputStream)) throw IOException("rootStartFailed")
            synced = true
        }
        Frames.write(process.outputStream, request)
        Frames.read(process.inputStream) ?: throw IOException("rootDisconnected")
    }

    // The deadline is the caller's: a pending authorization blocks the read until the person answers.
    private fun <T> bounded(timeoutMs: Long, action: () -> T): T {
        // Closing the process alone cannot wake a caller waiting on an uninterruptible pipe.
        val task = synchronized(guard) {
            if (closed.get()) throw IOException("rootDisconnected")
            check(pending == null && mux == null)
            io.submit(Callable { action() }).also { pending = it }
        }
        try {
            return task.get(timeoutMs.coerceAtLeast(1), TimeUnit.MILLISECONDS)
        } catch (_: TimeoutException) {
            close(); throw IOException("rootTimeout")
        } catch (_: InterruptedException) {
            close(); Thread.currentThread().interrupt(); throw IOException("rootCancelled")
        } catch (_: CancellationException) {
            throw IOException("rootCancelled")
        } catch (_: Exception) {
            close(); throw IOException("rootStartFailed")
        } finally {
            synchronized(guard) { pending = null }
        }
    }

    override fun close() {
        val current = synchronized(guard) {
            if (!closed.compareAndSet(false, true)) return
            pending?.cancel(true)
            mux
        }
        current?.close()
        io.shutdownNow()
        // Closing a pipe another thread reads can block, so not on the caller's thread. Our
        // server also exits on stdin EOF; killing su revokes nothing at the manager.
        thread(isDaemon = true, name = "dsh-root-close") {
            runCatching { process.destroyForcibly() }
            runCatching { process.outputStream.close() }
            runCatching { process.inputStream.close() }
            runCatching { process.errorStream.close() }
        }
    }

    companion object {
        fun launch(command: List<String>, spawn: (List<String>) -> Process = { ProcessBuilder(it).start() }): RootProcess =
            try { RootProcess(spawn(command)) } catch (_: Exception) { throw IOException("rootStartFailed") }
    }
}
