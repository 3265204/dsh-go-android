package dsh.app.phone.a11y

import dsh.app.phone.background.BackgroundFrameReadiness
import org.junit.Assert.*
import org.junit.Test

class ScreenFrameContentTest {
    private fun blank(background: Boolean, width: Int = 1080, height: Int = 2400,
                      paint: (Int, IntArray) -> Unit): Boolean {
        var reads = 0
        val result = ScreenFrameContent.isBlank(width, height, background) { y, row ->
            assertTrue(y in 0 until height)
            row.fill(0xff000000.toInt())
            paint(y, row)
            reads++
        }
        assertTrue("bounded row reads: $reads", reads <= 455)
        return result
    }

    private fun sparseLabel(y: Int, row: IntArray) {
        if (y in 621..641) {
            for (x in 380..556 step 12) row.fill(0xffcccccc.toInt(), x, x + 4)
        }
    }

    @Test fun mainScreenDoesNotDiscardASingleLabelOnBlack() {
        assertFalse(blank(false, paint = ::sparseLabel))
    }

    @Test fun virtualDisplayDoesNotDiscardASingleLabelOnBlack() {
        assertFalse(blank(true, paint = ::sparseLabel))
        assertFalse(blank(true, 1600, 900, ::sparseLabel))
    }

    @Test fun blackDimNoiseSystemBarsAndSingleProgressLineRemainUnavailable() {
        for (background in listOf(false, true)) {
            assertTrue(blank(background) { _, _ -> })
            assertTrue(blank(background, 1, 1) { _, _ -> })
            assertTrue(blank(background) { _, row -> row.fill(0xff0b0b0b.toInt()) })
            assertTrue(blank(background) { y, row ->
                row[(y * 137) % row.size] = -1
                if (y in 15..44 || y in 2350..2372) {
                    for (x in 115..255 step 12) row.fill(-1, x, x + 5)
                }
                if (y in 920..931) row.fill(-1, 350, 750)
            })
        }
    }

    @Test fun brightImagesShortCircuitWithoutScanningTheWholeScreen() {
        for (background in listOf(false, true)) {
            var reads = 0
            assertFalse(blank(background) { _, row -> reads++; row.fill(-1) })
            assertTrue(reads <= 2)
        }
    }

    @Test fun blackFrameGetsOnlyOneRetryWithinTheOriginalBudget() {
        val next = BackgroundFrameReadiness::next
        assertEquals(BackgroundFrameReadiness.Next.RETRY, next(true, 0, 300L))
        assertEquals(BackgroundFrameReadiness.Next.NOT_READY, next(true, 1, 100L))
        assertEquals(BackgroundFrameReadiness.Next.READY, next(false, 1, 100L))
        assertEquals(BackgroundFrameReadiness.Next.NOT_READY, next(true, 0, 0L))
        assertEquals(13L, BackgroundFrameReadiness.retryWaitMs(13L))
        assertEquals(0L, BackgroundFrameReadiness.retryWaitMs(-1L))
    }
}
