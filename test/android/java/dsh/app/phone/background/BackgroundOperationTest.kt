package dsh.app.phone.background

import dsh.app.phone.PhoneAppIdentity
import dsh.app.phone.PhoneStatusPush
import dsh.app.phone.capacityStatusForDelivery
import dsh.app.phone.phoneNeedsPeriodicTick
import dsh.app.phone.runtime.ConditionCheck
import dsh.app.phone.runtime.WaitedFor
import org.junit.Assert.*
import org.junit.Test

class BackgroundOperationTest {
    @Test fun lockedActionsNeedTheActualForegroundAppOnTheOriginalIndependentDisplay() {
        val target = PhoneAppIdentity("example.notes", 10123)
        for (op in listOf(Proto.OP_OBSERVE, Proto.OP_TAP, Proto.OP_SCROLL, Proto.OP_TEXT,
                          Proto.OP_KEY, Proto.OP_COORDINATE, Proto.OP_REPLAY_NAVIGATION)) {
            assertTrue(BackgroundPolicy.canContinueLocked(op, 3, 3, target, target.copy(), false))
            assertFalse(BackgroundPolicy.canContinueLocked(op, 0, 0, target, target, false))
            assertFalse(BackgroundPolicy.canContinueLocked(op, 3, 4, target, target, false))
            assertFalse(BackgroundPolicy.canContinueLocked(op, 3, null, target, target, false))
            assertFalse(BackgroundPolicy.canContinueLocked(op, 3, 3, null, target, false))
            assertFalse(BackgroundPolicy.canContinueLocked(op, 3, 3, target, null, false))
            assertFalse(BackgroundPolicy.canContinueLocked(op, 3, 3, target, target.copy(uid = 10124), false))
            assertFalse(BackgroundPolicy.canContinueLocked(op, 3, 3, target, target.copy(packageName = "other.app"), false))
            assertFalse(BackgroundPolicy.canContinueLocked(op, 3, 3, target, target, true))
        }
        for (op in listOf(Proto.OP_CREATE, Proto.OP_HANDOFF_TO_MAIN, Proto.OP_PREVIEW,
                          Proto.OP_SELF_CHECK_PROBE, Proto.OP_SELF_CHECK_TARGET_READ, "unknown")) {
            for (scoped in listOf(false, true)) {
                assertFalse(BackgroundPolicy.canContinueLocked(op, 3, 3, target, target, scoped))
            }
        }
    }

    @Test fun lockedAppSwitchCanLaunchAnotherAppButCannotCreateOrSelectADisplay() {
        val original = PhoneAppIdentity("example.notes", 10123)
        val editor = PhoneAppIdentity("example.editor", 10124)
        fun allowed(display: Int, confirmed: Int?, scoped: Boolean = true) =
            BackgroundPolicy.canContinueLocked(Proto.OP_LAUNCH, display, confirmed, editor, original, scoped)
        assertTrue(allowed(7, 7))
        assertFalse(allowed(7, 7, false))
        assertFalse(allowed(0, 0))
        assertFalse(allowed(7, null))
        assertFalse(allowed(7, 8))
        assertFalse(BackgroundPolicy.canContinueLocked(Proto.OP_LAUNCH, 7, 7, null, original, true))
    }

    @Test fun onlyOneStatusPushWaitsAndChangesDuringSamplingAreNotLost() {
        val queue = ArrayDeque<Runnable>()
        val sampled = mutableListOf<Int>()
        var value = 0
        lateinit var push: PhoneStatusPush
        push = PhoneStatusPush({ queue.addLast(it) }) {
            sampled += value
            if (sampled.size == 1) repeat(1000) { value++; push.request() }
        }
        repeat(1000) { value++; push.request() }
        assertEquals(1, queue.size)
        queue.removeFirst().run()
        assertEquals(1, queue.size)
        queue.removeFirst().run()
        assertEquals(listOf(1000, 2000), sampled)
        assertTrue(queue.isEmpty())
    }

    @Test fun noIdlePollingAfterTheSettingsPageLeavesUnlessWorkNeedsIt() {
        fun needed(visible: Boolean = false, settings: Boolean = false, sinks: Boolean = true,
                   owner: Boolean = false, held: Int = 0, parked: Boolean = false, recovery: Boolean = false) =
            phoneNeedsPeriodicTick(owner, held, parked, enabled = true, a11yConnected = !recovery,
                a11yKeeperGranted = true, appVisible = visible, hasSinks = sinks, settingsObserving = settings)
        assertTrue(needed(visible = true, settings = true))
        assertFalse(needed(visible = true))
        assertFalse(needed(settings = true))
        assertFalse(needed(visible = true, settings = true, sinks = false))
        assertTrue(needed(owner = true))
        assertTrue(needed(held = 1))
        assertTrue(needed(parked = true))
        assertTrue(needed(recovery = true))
    }

    @Test fun aLimitChangeCannotPublishAnOldEffectiveCapacityUnderTheNewLimit() {
        val capacity = BackgroundPolicy.capacity("shizuku", true, false, 1, 3)
        assertEquals(1, capacity.effective)
        assertEquals("transportSerial", capacity.reason)
        val block = BackgroundControl.Parallelism(3, 1, capacity.reason).map(2)
        val snapshot = mapOf("statusRevision" to 7L, "background" to mapOf("mode" to "shizuku", "parallelism" to block))
        assertSame(snapshot, capacityStatusForDelivery(snapshot, 3))
        assertEquals(mapOf("statusRevision" to 7L, "background" to mapOf("mode" to "shizuku")),
            capacityStatusForDelivery(snapshot, 1))
        assertEquals(2, block["heldSlots"])
        assertEquals(0, BackgroundPolicy.capacity("off", true, false, 3, 2).effective)
        assertEquals(0, BackgroundPolicy.capacity("adb", true, true, 3, 2).effective)
        assertEquals(0, BackgroundPolicy.capacity("root", true, false, 0, 2).effective)
        assertEquals(2, BackgroundPolicy.capacity("sui", true, false, 3, 2).effective)
    }

    @Test fun oldKeepAttemptsCannotRestoreAClosedOrReplacedChannel() {
        for (mode in PrivilegedKeepState.MODES) {
            assertFalse(PrivilegedKeepState(mode, false, true).enabled)
            assertFalse(PrivilegedKeepState(mode, true, false).enabled)
            val keep = PrivilegedKeepState(mode, true, true)
            val first = checkNotNull(keep.begin(0))
            assertNull(keep.begin(1))
            val clear = keep.configure("off")
            assertFalse(keep.current(first))
            assertTrue(keep.saved(clear, true))
            keep.select("off")
            keep.complete(first, true, null, false, 2)
            assertFalse(keep.enabled)
            assertEquals("disabled", keep.map(false)["phase"])
            assertNull(keep.begin(10_000))
            keep.select(mode)
            val old = keep.configure(mode)
            val replacement = keep.configure("off")
            assertFalse(keep.saved(old, true))
            assertTrue(keep.saved(replacement, true))
            assertFalse(keep.enabled)
        }
    }

    @Test fun failedRecoveryBacksOffAndOneActualReconnectIsEnough() {
        val keep = PrivilegedKeepState("adb", true, true)
        val ticket = checkNotNull(keep.begin(0))
        assertTrue(keep.takeWirelessAttempt(ticket))
        assertFalse(keep.takeWirelessAttempt(ticket))
        keep.complete(ticket, false, "connectFailed", false, 100)
        assertNull(keep.begin(5099))
        val next = checkNotNull(keep.begin(5100))
        keep.complete(next, true, null, false, 5200)
        assertEquals("connected", keep.map(true)["phase"])
        assertEquals("waiting", keep.map(false)["phase"])
        assertFalse(keep.takeWirelessAttempt(next))
    }

    @Test fun conditionPollingStopsOnEvidenceOrDeadlineWithoutSpinningOrReplayingAnAction() {
        var now = 0L
        var reads = 0
        fun poll(until: Int) = BackgroundRuntime.poll(
            initial = 0, timeoutMs = 650, remainingMs = { 2000 - now }, nowMs = { now },
            sleep = { assertTrue(it in 1..250L); now += it }, cancelled = { false }, read = { ++reads },
            condition = { if (it >= until) ConditionCheck.Met else ConditionCheck.Pending },
        )
        assertEquals(WaitedFor.EXPECT, poll(0).waitedFor)
        assertEquals(0, reads)
        assertEquals(0L, now)
        assertEquals(WaitedFor.EXPECT, poll(1).waitedFor)
        assertEquals(1, reads)
        assertEquals(250L, now)
        reads = 0
        now = 0
        val timedOut = poll(3)
        assertEquals(WaitedFor.TIMEOUT, timedOut.waitedFor)
        assertEquals(650L, timedOut.waitMs)
        assertEquals(2, reads)
    }

    @Test fun cancellationDuringAWaitCannotStartAnotherObservation() {
        var now = 0L
        assertThrows(InterruptedException::class.java) {
            BackgroundRuntime.poll(initial = 1, timeoutMs = 2000, remainingMs = { 3000 - now }, nowMs = { now },
                sleep = { now += it }, cancelled = { now > 0 }, read = { error("read after cancellation") })
        }
        assertEquals(250L, now)
    }
}
