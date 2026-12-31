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
        freshTask: Boolean = false,
        tree: () -> String,
    ) = BackgroundFrameReadiness.observe(check, { now }, { now += it },
        capture = { budget -> captures += budget; frame() },
        read = { image -> reads += image; tree() },
        populated = { it.isNotEmpty() }, freshTask = freshTask)

    @Test fun windowRegistrationWaitsOnTheOriginalDisplayAndStopsAsSoonAsItIsPopulated() {
        var reads = 0
        var refreshes = 0
        fun await(vararg replies: List<String>?, refresh: Boolean = true): List<String>? =
            BackgroundFrameReadiness.awaitWindowList({ now }, { now += it },
                { replies[minOf(reads++, replies.lastIndex)] },
                { it?.isEmpty() == true }, { refreshes++; refresh })
        assertEquals(listOf("app"), await(emptyList(), listOf("app")))
        assertEquals(16L, now)
        assertEquals(1, refreshes)
        assertNull(await(null))
        assertEquals(listOf("overlay"), await(listOf("overlay")))
        assertEquals(1, refreshes)
        assertEquals(4, reads)
        assertEquals(emptyList<String>(), await(emptyList(), refresh = false))
        assertEquals(5, reads)
        assertEquals(emptyList<String>(), await(emptyList()))
        assertEquals(10, reads)
        assertEquals(272L, now)
    }

    @Test fun sameConnectionCanOutlastMissingDisplayAndDelayedRootRegistration() {
        val states = listOf(null, emptyList(), listOf(null), listOf(null), listOf("target"))
        var reads = 0
        val result = BackgroundFrameReadiness.awaitWindowList({ now }, { now += it }, { states[reads++] },
            { it.isNullOrEmpty() || it.singleOrNull() == null }, { true })
        assertEquals(listOf("target"), result)
        assertEquals(240L, now)
        assertEquals(5, reads)
    }

    @Test fun slowRootLookupDoesNotMultiplyAPlatformTimeoutByFive() {
        var attempts = 0
        var refreshes = 0
        val result = BackgroundFrameReadiness.awaitWindowList({ now }, { now += it },
            { now += 2000L; ++attempts }, { true }, { refreshes++; true })
        assertEquals(1, result)
        assertEquals(1, attempts)
        assertEquals(0, refreshes)
        assertEquals(2000L, now)
    }

    @Test fun windowBudgetIncludesBackoffAndCacheInvalidationButKeepsCompletedRoots() {
        var attempts = 0
        var refreshes = 0
        fun await(readMs: Long = 0, extraSleep: Long = 0, refreshMs: Long = 0) =
            BackgroundFrameReadiness.awaitWindowList({ now }, { now += it + extraSleep },
                { now += readMs; ++attempts }, { true }, { now += refreshMs; refreshes++; true })
        assertEquals(1, await(readMs = 485))
        assertEquals(485L, now)
        assertEquals(2, await(extraSleep = 500))
        assertEquals(0, refreshes)
        assertEquals(3, await(refreshMs = 500))
        assertEquals(1, refreshes)
        val result = BackgroundFrameReadiness.awaitWindowList({ now }, { now += it },
            { if (++attempts == 4) null else { now += 2000L; "target" } }, { it == null }, { true })
        assertEquals("target", result)
        assertEquals(5, attempts)
    }

    @Test fun slowUnavailableTreeIsNotRepeatedByTheLaunchWaitOrJoinedToEarlierPixels() {
        for (launch in listOf(true, false)) {
            val start = now
            val (image, tree) = observe(freshTask = launch) {
                now += 2000L
                throw Fault("treeUnavailable")
            }
            assertNull(image.getOrNull())
            assertEquals("treeUnavailable", (tree.exceptionOrNull() as Fault).code)
            assertEquals(start + 2000L, now)
        }
        assertEquals(listOf(null, "ready"), reads)
        assertEquals(listOf(2500L), captures)
    }

    @Test fun launchCanRecoverFromBriefRegistrationGapsButStopsAfterASlowRetry() {
        val (image, tree) = observe(frame = { "app" }, freshTask = true) {
            if (reads.size == 1) throw Fault("treeUnavailable")
            "native"
        }
        assertEquals("native", tree.getOrThrow())
        assertEquals("app", image.getOrThrow())
        assertEquals(500L, now)
        val (stale, retry) = observe {
            if (reads.size > 4) now += 2000L
            throw Fault("treeUnavailable")
        }
        assertEquals(2750L, now)
        assertEquals(5, reads.size)
        assertNull(stale.getOrNull())
        assertEquals("treeUnavailable", (retry.exceptionOrNull() as Fault).code)
    }

    @Test fun finalLookupTimeoutCannotPublishAnUnverifiedFrame() {
        val (image, tree) = observe(freshTask = true) {
            if (reads.size == 1) "app" else {
                now += 2000L
                throw Fault("treeUnavailable")
            }
        }
        assertTrue(image.isSuccess)
        assertNull(image.getOrNull())
        assertEquals("treeUnavailable", (tree.exceptionOrNull() as Fault).code)
        assertEquals(2, reads.size)
        assertEquals(2250L, now)
    }

    @Test fun firstTreeLookupConsumesTheOriginalLaunchBudget() {
        val (image, tree) = observe(freshTask = true) {
            if (reads.size == 1) now += 3200L
            "native"
        }
        assertEquals("native", tree.getOrThrow())
        assertEquals("ready", image.getOrThrow())
        assertEquals(listOf(300L), captures)
        assertEquals(3200L, now)
    }

    @Test fun missingChildrenAreReadOnceMoreBeforeMatchingInTheSameWindow() {
        val original = BackgroundVisualObservation.Window(7, 0, 0, 720, 1600)
        var calls = 0
        fun settle(first: BackgroundVisualObservation.Window?, second: BackgroundVisualObservation.Window?, partial: Boolean) =
            BackgroundFrameReadiness.readSettledTree({ now += it },
                { if (++calls == 1) first to 0 else second to 1 }, { it.first }, { partial })
        assertEquals(1, settle(original, original, true).second)
        assertEquals(2, calls)
        assertEquals(32L, now)
        for (changed in listOf(null, original.copy(id = 8), original.copy(left = 2))) {
            calls = 0
            val fault = assertThrows(Fault::class.java) { settle(original, changed, true) }
            assertEquals("displayTargetChanged", fault.code)
            assertEquals(2, calls)
        }
        calls = 0
        assertEquals(0, settle(original, original, false).second)
        assertEquals(1, calls)
        calls = 0
        assertEquals(0, settle(null, original, true).second)
        assertEquals(1, calls)
    }

    @Test fun missingChildrenCannotTurnACancellationOrProtectedWindowIntoARead() {
        val original = BackgroundVisualObservation.Window(7, 0, 0, 720, 1600)
        var calls = 0
        assertThrows(InterruptedException::class.java) {
            BackgroundFrameReadiness.readSettledTree({ throw InterruptedException() },
                { ++calls }, { original }, { true })
        }
        assertEquals(1, calls)
        val fault = assertThrows(Fault::class.java) {
            BackgroundFrameReadiness.readSettledTree<Int>({ now += it },
                { calls++; throw Fault("secureWindow") }, { original }, { true })
        }
        assertEquals("secureWindow", fault.code)
        assertEquals(2, calls)
        assertEquals(0L, now)
    }

    @Test fun windowRegistrationCancellationCannotTriggerAnotherRead() {
        var reads = 0
        assertThrows(InterruptedException::class.java) {
            BackgroundFrameReadiness.awaitWindowList({ now }, { throw InterruptedException() },
                { ++reads }, { true }, { true })
        }
        assertEquals(1, reads)
    }

    @Test fun freshTaskWaitsForTheStartingWindowToClearEvenIfTheFirstTreeIsPopulated() {
        val (image, tree) = observe(frame = { if (now < 200L) "starting" else "app" }, freshTask = true) { "native" }
        assertEquals("app", image.getOrThrow())
        assertEquals("native", tree.getOrThrow())
        assertEquals(listOf(null, "app"), reads)
        assertEquals(listOf(2500L), captures)
        assertEquals(250L, now)
    }

    @Test fun startingWindowNeverSubstitutesForASecureOrCancelledObservation() {
        val (image, tree) = observe(freshTask = true) { throw Fault("secureWindow") }
        assertNull(image.getOrThrow())
        assertEquals("secureWindow", (tree.exceptionOrNull() as Fault).code)
        assertThrows(InterruptedException::class.java) {
            observe(check = { if (now > 0L) throw InterruptedException() }, freshTask = true) { "ready" }
        }
        assertTrue(captures.isEmpty())
    }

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
