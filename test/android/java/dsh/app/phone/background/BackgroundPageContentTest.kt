package dsh.app.phone.background

import dsh.app.phone.PhoneAppIdentity
import dsh.app.phone.a11y.VisualFrame
import org.junit.Assert.*
import org.junit.Test

class BackgroundPageContentTest {
    private val origin = BackgroundCoordinateObservation.Scope(Any(), "owner", PhoneAppIdentity("test.app", 10123), true)
    private val viewport = ElementBounds(0, 0, 720, 1600)
    private val original = BackgroundPageContent.Scope(origin, 1, "Article", viewport, viewport)

    @Test fun headersAndNavigationDoNotStandInForPageText() {
        for (height in listOf(720, 1600, 2840)) {
            val coverage = BackgroundPageContent(height)
            repeat(5) { coverage.add("Menu $it", height - 125, height - 29) }
            repeat(5) { coverage.add("Header $it", 36, 89) }
            coverage.add("   ", 0, height)
            assertFalse(coverage.bodyLabel)
            assertTrue(coverage.needsPixels)
            coverage.add("Article", height / 3, height / 3 + 50)
            assertTrue(coverage.bodyLabel)
            assertFalse(coverage.needsPixels)
        }
    }

    @Test fun aFewLabelsStillNeedOcrAndInvalidBoundsAreNotBodyText() {
        val page = BackgroundPageContent(1600)
        repeat(9) { page.add("hidden", 650, 640) }
        assertTrue(page.needsPixels)
        assertFalse(page.bodyLabel)
        val short = BackgroundPageContent(1600)
        repeat(4) { short.add("line", 500, 600) }
        assertTrue(short.bodyLabel)
        assertTrue(short.needsPixels)
    }

    @Test fun emptyWhiteContentBehindToolbarDoesNotLookReady() {
        fun sample(body: Boolean): VisualFrame = VisualFrame.capture(720, 1600) { y, row ->
            row.fill(if (y < 200 || y > 1340) 0xff101010.toInt() else 0xfffefefe.toInt())
            if (body && y in 700..740) row.fill(0xff111111.toInt(), 250, 470)
        }
        assertFalse(sample(false).hasBodyDetail())
        assertTrue(sample(true).hasBodyDetail())
    }

    @Test fun coldModelCanUseMoreOfTheSameTotalBudget() {
        assertEquals(4_100L, BackgroundLocalOcr.deadline(0L, 100L, coldStart = true))
        assertEquals(2_600L, BackgroundLocalOcr.deadline(0L, 100L, coldStart = false))
        assertEquals(5_000L, BackgroundLocalOcr.deadline(200L, 2_500L, coldStart = true))
        assertEquals(5_000L, BackgroundLocalOcr.deadline(200L, 5_200L, coldStart = false))
    }

    @Test fun anExpiredLaunchCannotStartAnotherTreeReadOrCarryOldPixels() {
        var elapsed = 0L
        var trees = 0
        val (shot, tree) = BackgroundFrameReadiness.observe(
            { }, { elapsed }, { elapsed += 4_000L }, { "splash" }, { ++trees },
            populated = { false })
        assertNull(shot.getOrThrow())
        assertEquals(1, tree.getOrThrow())
        assertEquals(1, trees)
    }

    private var now = 0L
    private var captures = 0
    private var reads = 0

    private fun page(
        readyAt: Long,
        scope: () -> BackgroundPageContent.Scope? = { original },
        check: (() -> Unit)? = {},
    ) = BackgroundFrameReadiness.observe(check, { now }, { now += it },
        capture = { ms ->
            assertTrue(ms in 1..2500)
            captures++
            if (now >= readyAt) "article" else "loading"
        },
        read = { frame -> reads++; scope() to frame },
        populated = { true }, freshTask = true,
        page = { it.first }, waitingForBody = { frame, _, _ -> frame == "loading" })

    @Test fun onlyRechecksTheBlankBodyAndPairsNewPixelsWithANewTree() {
        val (shot, tree) = page(1400)
        assertEquals("article", shot.getOrThrow())
        assertEquals(original to "article", tree.getOrThrow())
        assertTrue(captures in 2..5)
        assertEquals(captures + 1, reads)
        assertTrue(now in 1400..3500)
    }

    @Test fun aReadyBodyAndRegularReadsAreSingleCapture() {
        page(0)
        assertEquals(1, captures)
        assertEquals(250L, now)
        page(Long.MAX_VALUE, check = null)
        assertEquals(2, captures)
        assertEquals(250L, now)
    }

    @Test fun bodyWaitIsBoundedAndNeverReusesAnEarlierRejectedWindow() {
        val (shot, _) = page(Long.MAX_VALUE)
        assertEquals("loading", shot.getOrThrow())
        assertTrue(now <= 2000)
        assertTrue(captures in 2..5)
        val first = captures
        val changed = page(Long.MAX_VALUE, scope = { if (captures > first + 1) original.copy(task = 9) else original })
        assertNull(changed.first.getOrNull())
        assertNull(changed.second.getOrNull())
        assertEquals(first + 2, captures)
    }

    @Test fun slidingWindowGetsFreshPixelsOnlyAfterItEntersTheDisplay() {
        val incoming = BackgroundVisualObservation.Window(10, 405, 63, 1068, 1537)
        assertFalse(incoming.fits(720, 1600))
        assertTrue(BackgroundVisualObservation.Window(20, 0, 0, 720, 1600).fits(720, 1600))
        val sliding = original.copy(bounds = null)
        assertTrue(sliding.continues(original))
        assertFalse(original.continues(sliding))
        assertFalse(sliding.continues(original.copy(task = 7)))
        val (frame, tree) = page(1200L, scope = { if (now < 350L) sliding else original })
        assertEquals("article", frame.getOrThrow())
        assertEquals(original to "article", tree.getOrThrow())
    }

    @Test fun anEnteringWindowMayPassThroughMoreThanOneTemporaryRectangle() {
        val entering = original.copy(bounds = null)
        val almost = original.copy(bounds = ElementBounds(4, 3, 716, 1597))
        val (shot, tree) = page(1400, scope = { when {
            now < 300L -> entering
            now < 600L -> almost
            else -> original
        } })
        assertEquals("article", shot.getOrThrow())
        assertEquals(original to "article", tree.getOrThrow())
    }

    @Test fun firstVisibleFrameCanBeJustInsideTheViewportBeforeFillingIt() {
        for ((w, h, incoming) in listOf(
            Triple(720, 1600, ElementBounds(0, 0, 720, 1599)),
            Triple(1600, 720, ElementBounds(1, 0, 1599, 719)),
            Triple(1600, 720, ElementBounds(2, 1, 1598, 718)),
        )) {
            val full = ElementBounds(0, 0, w, h)
            val first = original.copy(bounds = incoming, viewport = full)
            val stable = first.copy(bounds = full)
            val start = now
            val (image, tree) = page(start + 1200L, scope = { if (now - start < 350L) first else stable })
            assertEquals("article", image.getOrThrow())
            assertEquals(stable to "article", tree.getOrThrow())
            assertFalse(stable.continues(first))
            assertFalse(first.continues(stable.copy(task = 2)))
            assertFalse(first.continues(stable.copy(activity = "Dialog")))
            assertFalse(first.continues(stable.copy(bounds = full.copy(left = 4))))
            assertFalse(first.copy(bounds = full.copy(top = 12)).continues(stable))
        }
    }

    @Test fun oneExtraReadForTheLastPixelDoesNotRepeatAStableInsetForever() {
        val full = checkNotNull(original.bounds)
        val inset = original.copy(bounds = full.copy(bottom = 1599), viewport = full)
        val (shot, tree) = BackgroundFrameReadiness.observe(
            {}, { now }, { now += it }, { ++captures }, { inset },
            populated = { true }, freshTask = true, page = { it },
            waitingForBody = { _, scope, first -> first && scope.isFillingDisplay })
        assertEquals(2, captures)
        assertEquals(2, shot.getOrThrow())
        assertEquals(inset, tree.getOrThrow())
    }

    @Test fun fullscreenEndsTheTransitionAndRestoresExactWindowChecks() {
        val inset = original.copy(bounds = viewport.copy(bottom = 1599))
        assertFalse(inset.continues(inset.copy(viewport = viewport.copy(right = 900))))
        assertFalse(inset.continues(original.copy(bounds = null)))
        val (shot, tree) = page(Long.MAX_VALUE, scope = { when (captures) {
            0, 1 -> inset
            2 -> original
            else -> inset
        } })
        assertEquals(3, captures)
        assertNull(shot.getOrNull())
        assertEquals("displayTargetChanged", (tree.exceptionOrNull() as Fault).code)
    }

    @Test fun changedAppDisplayWindowOrUnknownScopeCannotKeepAnEarlierRead() {
        for (replacement in listOf(null, original.copy(activity = "Dialog"),
            original.copy(origin = origin.copy(owner = "other")), original.copy(origin = origin.copy(display = Any())),
            original.copy(origin = origin.copy(target = PhoneAppIdentity("other.app", 10124))),
            original.copy(bounds = checkNotNull(original.bounds).copy(bottom = 720)))) {
            val first = captures
            val (shot, tree) = page(Long.MAX_VALUE, scope = { if (captures > first + 1) replacement else original })
            assertNull(shot.getOrNull())
            assertEquals("displayTargetChanged", (tree.exceptionOrNull() as Fault).code)
        }
    }

    @Test fun secureOrCancelledLaunchDoesNotKeepAnOldImage() {
        val protected = page(Long.MAX_VALUE, scope = {
            if (captures > 1) throw Fault("secureWindow")
            original
        })
        assertEquals("secureWindow", (protected.second.exceptionOrNull() as Fault).code)
        assertEquals(2, captures)
        val base = now
        assertThrows(InterruptedException::class.java) {
            page(Long.MAX_VALUE, check = { if (now - base > 250) throw InterruptedException() })
        }
        assertEquals(3, captures)
    }
}
