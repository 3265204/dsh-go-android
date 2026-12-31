package dsh.app.phone.background

import org.junit.Assert.*
import org.junit.Test

class BackgroundFrameReadinessTest {
    private var now = 0L
    private val captures = mutableListOf<Long>()
    private val reads = mutableListOf<String?>()

    private fun observe(
        check: (() -> Unit)? = {},
        frame: () -> String = { if (now < 750) "splash" else "ready" },
        tree: () -> String,
    ) = BackgroundFrameReadiness.observe(check, { now }, { now += it },
        capture = { budget -> captures += budget; frame() },
        read = { image -> reads += image; tree() },
        populated = { it.isNotEmpty() })

    @Test fun launchNeverPairsASplashFrameWithAReadyTree() {
        val (image, tree) = observe { if (now < 750) "" else "ready" }
        assertEquals("ready", tree.getOrThrow())
        assertEquals("ready", image.getOrThrow())
        assertEquals(listOf("splash", null, null, null, "ready"), reads)
        assertEquals(listOf(2500L, 2500L), captures)
    }

    @Test fun secureWindowCannotBeRetriedIntoANormalImage() {
        val (_, tree) = observe { if (now == 0L) throw Fault("secureWindow") else "new" }
        assertEquals("secureWindow", (tree.exceptionOrNull() as? Fault)?.code)
        assertEquals(1, reads.size)
        assertEquals(0L, now)
    }

    @Test fun cancelledLaunchDoesNotCaptureAgain() {
        assertThrows(InterruptedException::class.java) {
            observe(check = { if (now >= 250) throw InterruptedException() }) { "" }
        }
        assertEquals(1, captures.size)
        assertEquals(1, reads.size)
    }

    @Test fun canvasWithoutNodesStillGetsFreshPixelsWithinTheOriginalBudget() {
        val (image, tree) = observe { "" }
        assertEquals("", tree.getOrThrow())
        assertEquals("ready", image.getOrThrow())
        assertEquals(2, captures.size)
        assertTrue(captures.last() in 1..2500L)
        assertTrue(now + captures.last() <= 3500L)
    }

    @Test fun readyLaunchAndOrdinaryObservationsAreSinglePass() {
        val ready = observe { "visible" }
        assertEquals("visible", ready.second.getOrThrow())
        val poor = observe(check = null) { "" }
        assertEquals("", poor.second.getOrThrow())
        assertEquals(0L, now)
        assertEquals(2, captures.size)
        assertEquals(2, reads.size)
    }

    @Test fun failedCaptureKeepsTheTreeButNeverBorrowsTheFirstImage() {
        val (image, tree) = observe(frame = { if (now == 0L) "splash" else throw Fault("screenshotFailed") }) {
            if (now == 0L) "" else "ready"
        }
        assertEquals("ready", tree.getOrThrow())
        assertTrue(image.isFailure)
        assertNull(reads.last())
    }
}
