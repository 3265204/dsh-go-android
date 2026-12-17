package dsh.app.phone.background

import java.io.IOException
import java.util.concurrent.TimeUnit
import java.util.concurrent.locks.ReentrantLock
import kotlin.concurrent.withLock

/** One channel's admission, including the complete reply. No IO or retirement callback under lock. */
internal class PrivilegedCalls(private val limit: Int = 1) {
    private enum class Admission { OPEN, RELEASE_ONLY, CLOSED }

    private val lock = ReentrantLock(true)
    private val changed = lock.newCondition()
    private var active = 0
    private var waiting = 0
    private var globals = 0
    private var exclusive = false
    @Volatile private var admission = Admission.OPEN
    @Volatile var destroyConfirmed = false
        private set
    init { require(limit in 1..3) }

    // Read by registry admission too; beforeSend may itself enter registry/Tasks while holding lock.
    fun alive(): Boolean = admission == Admission.OPEN
    fun releaseOnly(): Boolean = admission == Admission.RELEASE_ONLY
    fun retire() = lock.withLock { admission = Admission.CLOSED; changed.signalAll() }
    fun retireForRelease() = lock.withLock {
        if (admission == Admission.OPEN) admission = Admission.RELEASE_ONLY
        changed.signalAll()
    }

    fun <T> execute(global: Boolean = false, beforeSend: () -> Unit = {},
                    terminal: (T) -> Boolean = { false }, action: () -> T): T {
        enter(global, beforeSend)
        var ended = false
        try { return action().also { ended = terminal(it) } }
        finally { leave(global, ended) }
    }

    /** A sealed channel admits only typed owner release, after every old exchange drains. */
    fun <T> release(action: (retired: Boolean) -> T): T {
        val retired = admit(global = false, beforeSend = {}, release = true)
        try { return action(retired) }
        finally { leave(retired, false) }
    }

    internal fun enter(global: Boolean, beforeSend: () -> Unit) {
        admit(global, beforeSend, release = false)
    }

    private fun admit(global: Boolean, beforeSend: () -> Unit, release: Boolean): Boolean {
        lock.lockInterruptibly()
        try {
            if (global) globals++ else waiting++
            try {
                while (true) {
                    val state = admission
                    if (state == Admission.CLOSED || state == Admission.RELEASE_ONLY && !release)
                        throw IOException("deviceUnavailable")
                    val alone = global || state == Admission.RELEASE_ONLY
                    if (!exclusive && (if (alone) active == 0 else globals == 0 && active < limit)) {
                        // Client gate -> original resource IO lock. This callback only commits its pin.
                        beforeSend()
                        if (alone) exclusive = true else active++
                        return alone
                    }
                    changed.await()
                }
            } finally {
                if (global) globals-- else waiting--
                changed.signalAll()
            }
        } finally { lock.unlock() }
    }

    internal fun leave(global: Boolean, terminal: Boolean) = lock.withLock {
        if (global) exclusive = false else active--
        if (terminal) { destroyConfirmed = true; admission = Admission.CLOSED }
        changed.signalAll()
    }

    fun <T> tryPreview(action: () -> T): T? {
        if (!lock.tryLock(0, TimeUnit.NANOSECONDS)) return null
        try {
            if (!alive() || exclusive || globals != 0 || waiting != 0 || active == limit) return null
            active++
        } finally { lock.unlock() }
        try { return action() } finally { leave(false, false) }
    }
}
