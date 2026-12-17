package dsh.app.phone.background

import java.io.IOException
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import org.junit.Assert.*
import org.junit.Test

class PrivilegedCallsReleaseTest {
    @Test fun ordinaryReleaseDoesNotReserveOtherOwnersLanes() {
        val gate = PrivilegedCalls(3)
        gate.enter(false) {}
        try {
            assertFalse(gate.release { it })
            assertTrue(gate.alive())
        } finally {
            gate.leave(false, false)
        }
    }

    @Test fun retiredGateDoesNotAdmitNormalRequestsOrPreview() {
        val gate = PrivilegedCalls(3)
        gate.retireForRelease()
        assertFalse(gate.alive())
        assertTrue(gate.releaseOnly())
        assertNull(gate.tryPreview { error("preview admitted") })
        for (global in listOf(false, true)) {
            assertThrows(IOException::class.java) { gate.execute(global) { error("ordinary request admitted") } }
        }
        assertTrue(gate.release { it })
        assertTrue(gate.release { it }) // The peer's exact owner receipt can be looked up again.
        assertFalse(gate.destroyConfirmed)
        assertFalse(gate.alive())
    }

    @Test(timeout = 5_000) fun retiredReleasesWaitForOldExchangesAndNeverOverlap() {
        val gate = PrivilegedCalls(3)
        gate.enter(false) {}
        gate.retireForRelease()
        val worker = Executors.newFixedThreadPool(2)
        val waiting = CountDownLatch(1)
        val firstEntered = CountDownLatch(1)
        val finishFirst = CountDownLatch(1)
        val secondWaiting = CountDownLatch(1)
        val secondEntered = CountDownLatch(1)
        try {
            val first = worker.submit<Boolean> {
                waiting.countDown()
                gate.release { retired ->
                    firstEntered.countDown()
                    assertTrue(finishFirst.await(2, TimeUnit.SECONDS))
                    retired
                }
            }
            assertTrue(waiting.await(1, TimeUnit.SECONDS))
            assertFalse(firstEntered.await(50, TimeUnit.MILLISECONDS))
            gate.leave(false, false)
            assertTrue(firstEntered.await(1, TimeUnit.SECONDS))

            val second = worker.submit<Boolean> {
                secondWaiting.countDown()
                gate.release { retired -> secondEntered.countDown(); retired }
            }
            assertTrue(secondWaiting.await(1, TimeUnit.SECONDS))
            assertFalse(secondEntered.await(50, TimeUnit.MILLISECONDS))
            finishFirst.countDown()
            assertTrue(first.get(1, TimeUnit.SECONDS))
            assertTrue(second.get(1, TimeUnit.SECONDS))
        } finally {
            finishFirst.countDown()
            worker.shutdownNow()
        }
    }

    @Test(timeout = 5_000) fun explicitCloseInvalidatesAQueuedReleaseAndCannotBeReopened() {
        val gate = PrivilegedCalls()
        gate.enter(false) {}
        gate.retireForRelease()
        val worker = Executors.newSingleThreadExecutor()
        val waiting = CountDownLatch(1)
        try {
            val release = worker.submit<IOException> {
                waiting.countDown()
                assertThrows(IOException::class.java) { gate.release { error("release after close") } }
            }
            assertTrue(waiting.await(1, TimeUnit.SECONDS))
            gate.retire()
            gate.retireForRelease() // A late exchange failure must not reopen a hard-closed peer.
            assertEquals("deviceUnavailable", release.get(1, TimeUnit.SECONDS).message)
            assertFalse(gate.releaseOnly())
        } finally {
            gate.leave(false, false)
            worker.shutdownNow()
        }
    }

    @Test fun acknowledgedDestroyDisablesReleaseOnlyTraffic() {
        val gate = PrivilegedCalls()
        assertTrue(gate.execute(global = true, terminal = { it }) { true })
        gate.retireForRelease()
        assertTrue(gate.destroyConfirmed)
        assertFalse(gate.releaseOnly())
        assertThrows(IOException::class.java) { gate.release { error("release after destroy") } }
    }
}
