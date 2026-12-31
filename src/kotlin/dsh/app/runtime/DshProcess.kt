package dsh.app.runtime

import android.content.Context
import android.os.Process as AndroidProcess
import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import java.io.File
import java.io.IOException
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket
import java.nio.file.Files
import java.nio.file.NoSuchFileException
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread

/** Owns the Android Node process until its streams drain and its descendants exit. */
class DshProcess(
    private val context: Context,
    private val rootfs: File,
    private val listener: Listener,
) {
    interface Listener {
        /** Raw display line and a separate copy with streamed private-key bodies removed. */
        fun onLog(line: String, stream: String, storageLine: String = line)
        fun onReady(source: DshProcess, baseUrl: String, token: String)
        fun onExit(source: DshProcess, code: Int, expected: Boolean)
        /** Called under the process monitor: enqueue owner updates without waiting for its lock. */
        fun onStartupFailure(source: DshProcess)
    }

    @Volatile private var process: Process? = null
    @Volatile private var stopping = false
    @Volatile private var expectedExit = false
    @Volatile private var readyReported = false
    private val startupSignal = CountDownLatch(1)
    @Volatile private var waiter: Thread? = null
    @Volatile private var stopper: Thread? = null
    // Share captured identities across launcher replacement within this app
    // process. Both capture and cleanup use the shared state's monitor.
    private val cleanupState by lazy {
        RuntimeProcessOwnership.cleanupState(rootfs.canonicalPath, AndroidProcess.myUid())
    }
    private val cleanupKnown get() = cleanupState.known
    var port: Int = DEFAULT_PORT
        private set

    @Volatile var startupError: String? = null
        private set

    @Volatile var startupTokenTimedOut: Boolean = false
        private set

    val launchDiagnostics = LaunchDiagnostics()
    val executionMode: String? get() = launchDiagnostics.currentMode(process?.isAlive == true)

    fun start(
        environment: Map<String, String>,
        safe: Boolean,
        phone: Boolean,
        searchOverlay: Boolean,
        authOverlay: Boolean,
    ) {
        check(process == null) { "already started" }
        check(!reapStrays(allowObservationGap = true).ownedRemaining) { "runtime cleanup incomplete" }
        RuntimePrivacyGuest.prepare(rootfs)
        port = pickPort()
        val builder = NativeLaunch.prepare(rootfs, File(context.applicationInfo.nativeLibraryDir), port,
            environment, safe, phone, searchOverlay, authOverlay)
        if (stopping) {
            listener.onExit(this, 0, true)
            return
        }
        listener.onLog("[dsh-app] launch method: native", "system")
        val p = builder.start()
        process = p
        launchDiagnostics.spawned()
        val out = pump(p.inputStream.bufferedReader(), "stdout")
        val err = pump(p.errorStream.bufferedReader(), "stderr")
        waiter = thread(name = "dsh-wait", isDaemon = true) {
            val code = try { p.waitFor() } catch (_: InterruptedException) { -1 }
            startupSignal.countDown()
            // The fatal message is usually the last output: let the pumps drain it before reporting.
            try {
                out.join(2000)
                err.join(2000)
            } catch (_: InterruptedException) {
            }
            // Report after a running stop() has finished: its killStrays() must not hit the next launch.
            val stopThread = synchronized(this) {
                process = null
                stopper
            }
            stopThread?.join()
            // An unexpected parent exit can leave children behind too. Keep the
            // controller's ownership until this UID sweep has finished.
            if (stopThread == null) killStrays()
            listener.onExit(this, code, expectedExit)
        }
        // The port deadline starts only after a token. A stuck loader/Node can emit nothing.
        thread(name = "dsh-start-deadline", isDaemon = true) {
            if (startupSignal.await(TOKEN_TIMEOUT_MS, TimeUnit.MILLISECONDS)) return@thread
            synchronized(this) {
                // Token detection and stop share this lock; a late deadline cannot retire either.
                if (process === p && p.isAlive && !readyReported && !stopping) {
                    startupTokenTimedOut = true
                    failStart("no startup token received within ${TOKEN_TIMEOUT_MS / 1000}s")
                }
            }
        }
        if (stopping) stop()
    }

    /** Waits for cleanup and exit reporting; zero waits until completion. */
    fun awaitExit(millis: Long = 0): Boolean {
        // The waiter joins the stopper before reporting exit. Startup can fail
        // after spawning but before allocating it, so await the stopper then.
        val ending = waiter ?: stopper
        ending?.join(millis)
        return ending?.isAlive != true
    }

    /** Preserve a startup failure through cleanup and the service's later STOP. */
    @Synchronized fun failStart(message: String) {
        if (stopping) {
            // STOP may have preceded spawn, then setup failed before start's final stop().
            // Preserve its expected-exit/error facts while cleaning any process now present.
            stop(expected = false)
            return
        }
        startupError = message
        listener.onLog("[dsh-app] start failed: $message", "system")
        listener.onStartupFailure(this)
        stop(expected = false)
    }

    /** Allow Node to flush its state before forcing a stuck process to exit. */
    @Synchronized fun stop(expected: Boolean = true) {
        stopping = true
        startupSignal.countDown()
        if (expected) expectedExit = true
        if (stopper != null) return
        val p = process ?: return
        stopper = thread(name = "dsh-stop", isDaemon = true) {
            try {
                if (p.isAlive) p.destroy()
                waitExit(p, 7000)
            } finally {
                try {
                    if (p.isAlive) p.destroyForcibly()
                } finally {
                    // Reap children before waiting: an OEM Process.waitFor may not
                    // return until they exit. The waiter still retains this owner.
                    killStrays()
                    p.waitFor()
                }
            }
        }
    }

    private fun waitExit(p: Process, millis: Long): Boolean {
        val deadline = System.nanoTime() + millis * 1_000_000L
        while (p.isAlive && System.nanoTime() < deadline) Thread.sleep(100)
        return !p.isAlive
    }

    private fun signalOwned(record: RuntimeProcessRecord, value: Int) = runCatching {
        val current = RuntimeProcessOwnership.stat(File("/proc/${record.pid}/stat").readText())
        if (current?.second == record.started && Os.stat("/proc/${record.pid}").st_uid == AndroidProcess.myUid()) {
            Os.kill(record.pid, value)
        }
    }

    private fun pump(reader: java.io.BufferedReader, stream: String) = thread(name = "dsh-$stream", isDaemon = true) {
        val redactor = LogRedactor()
        try {
            reader.useLines { lines ->
                lines.forEach { line ->
                    listener.onLog(line, stream, redactor.line(line))
                    if (!readyReported) detectToken(line)
                }
            }
        } catch (_: Exception) {
        }
    }

    @Synchronized private fun detectToken(line: String) {
        if (readyReported || stopping) return
        val match = TOKEN_URL.find(line) ?: return
        val url = match.value
        val token = TOKEN_PARAM.find(url)?.groupValues?.get(1) ?: return
        readyReported = true
        startupSignal.countDown()
        val base = "http://127.0.0.1:$port"
        thread(name = "dsh-ready", isDaemon = true) {
            val deadline = System.currentTimeMillis() + 90_000
            var delayMs = 20L
            while (System.currentTimeMillis() < deadline && !stopping && process?.isAlive == true) {
                if (canConnect(port)) {
                    listener.onReady(this, base, token)
                    return@thread
                }
                Thread.sleep(delayMs)
                delayMs = when {
                    delayMs < 50L -> 50L
                    delayMs < 100L -> 100L
                    else -> 250L
                }
            }
            if (!stopping && process?.isAlive == true) {
                failStart("token seen but port $port never accepted connections")
            }
        }
    }

    /** Reads only this app's uid. Environment values are used for ownership, never logged. */
    private val processReader = object : RuntimeProcessReader {
        override fun pids(): List<Int> = (File("/proc").listFiles() ?: throw IOException("cannot enumerate /proc"))
            .mapNotNull { it.name.toIntOrNull() }
        override fun uid(pid: Int): Int? = try {
            Os.stat("/proc/$pid").st_uid
        } catch (error: ErrnoException) {
            if (error.errno == OsConstants.ENOENT || error.errno == OsConstants.ESRCH) null else throw error
        } catch (_: NoSuchFileException) { null }
        private fun text(pid: Int, name: String): String = Files.readAllBytes(File("/proc/$pid/$name").toPath()).toString(Charsets.UTF_8)
        override fun stat(pid: Int): String = text(pid, "stat")
        override fun command(pid: Int): String = text(pid, "cmdline")
        override fun environment(pid: Int): String = text(pid, "environ")
        override fun cwd(pid: Int): String = Os.readlink("/proc/$pid/cwd")
    }

    private fun processSnapshot(known: Set<Int> = emptySet()): RuntimeProcessSnapshot =
        RuntimeProcessOwnership.scan(processReader, AndroidProcess.myUid(), AndroidProcess.myPid(), known)

    private fun remember(snapshot: RuntimeProcessSnapshot) {
        snapshot.retired.forEach { cleanupKnown.remove(it) }
        for (record in snapshot.records) {
            if (cleanupKnown[record.pid]?.let { it != record.started } == true) cleanupKnown.remove(record.pid)
        }
    }

    /** Reap a captured process tree before releasing #17 ownership to another launch. */
    @Synchronized fun killStrays(): Boolean = reapStrays().complete

    internal data class CleanupResult(val complete: Boolean, val ownedRemaining: Boolean)

    /** Unknown ambient processes are not proof of ownership. Startup may
     * continue after reaping every captured identity, while
     * killStrays itself still reports the observation as incomplete. */
    @Synchronized internal fun reapStrays(allowObservationGap: Boolean = false): CleanupResult = synchronized(cleanupState) {
        reapStraysLocked(allowObservationGap)
    }

    private fun reapStraysLocked(allowObservationGap: Boolean): CleanupResult {
        val myPid = AndroidProcess.myPid()
        val roots = setOf(rootfs.absolutePath, rootfs.canonicalPath)
        val deadline = System.nanoTime() + 2_000_000_000L
        while (true) {
            // A persisted bare PID can be reused by a hidden, unrelated process.
            // Only captured identities supplement the current /proc enumeration.
            val snapshot = processSnapshot(cleanupKnown.keys)
            remember(snapshot)
            val owned = RuntimeProcessOwnership.owned(snapshot.records, roots, myPid, cleanupKnown)
            owned.forEach { cleanupKnown[it.pid] = it.started }
            val ownedRemaining = owned.isNotEmpty() || cleanupKnown.isNotEmpty()
            if (!ownedRemaining && snapshot.observed) return CleanupResult(true, false)
            owned.forEach { signalOwned(it, OsConstants.SIGKILL) }
            if ((!ownedRemaining && allowObservationGap) || System.nanoTime() >= deadline) {
                listener.onLog("[dsh-app] cleanup incomplete: ${owned.size} owned process(es) remain; " +
                    "${snapshot.uncertain.size} process observation(s) unavailable" +
                    if (snapshot.enumerationFailed) "; /proc enumeration unavailable" else "", "system")
                return CleanupResult(false, ownedRemaining)
            }
            Thread.sleep(25)
        }
    }

    companion object {
        const val DEFAULT_PORT = 3080
        // Bootstrap budget (not a device measurement); token-to-port retains its own 90 seconds.
        private const val TOKEN_TIMEOUT_MS = 180_000L
        private val TOKEN_URL = Regex("""https?://[^\s'"]*[?&#]token=[A-Za-z0-9._~%-]+""")
        private val TOKEN_PARAM = Regex("""[?&#]token=([A-Za-z0-9._~%-]+)""")

        fun canConnect(port: Int): Boolean = try {
            Socket().use { it.connect(InetSocketAddress("127.0.0.1", port), 500); true }
        } catch (_: Exception) {
            false
        }

        fun pickPort(): Int {
            for (candidate in DEFAULT_PORT..DEFAULT_PORT + 20) {
                try {
                    ServerSocket(candidate, 1, InetAddress.getByName("127.0.0.1")).close()
                    return candidate
                } catch (_: Exception) {
                }
            }
            return ServerSocket(0, 1, InetAddress.getByName("127.0.0.1")).use { it.localPort }
        }
    }
}

/** One sync(2): finished copies and renames are on disk before anything depends on them. */
internal fun syncFilesystems() {
    val sync = ProcessBuilder("/system/bin/sync").redirectErrorStream(true).start()
    sync.inputStream.use { it.readBytes() }
    val code = sync.waitFor()
    if (code != 0) throw IOException("sync exited with $code")
}
