package dsh.app.phone.background

import java.util.concurrent.CompletableFuture
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit.SECONDS
import org.junit.Assert.*
import org.junit.Test

class BackgroundPreviewTest {
    private val state = BackgroundPreviewState()
    private val frame = BackgroundPreviewState.Frame(2, 1, intArrayOf(1, 2), byteArrayOf(3))

    @Test fun previewSchedulesAtMostFiveEncodesPerSecondAndDeduplicatesStaticFrames() {
        assertNull(state.begin(0))
        state.configure(true)
        var started = 0
        var published = 0
        for (now in 0L until 10_000L) {
            val work = state.begin(now) ?: continue
            started++
            assertNull(state.begin(now + 200))
            if (state.changed(work, frame.pixels.copyOf(), 2, 1)) {
                state.publish(work, frame, now)
                published++
            }
            state.finish(work)
        }
        assertEquals(50, started)
        assertEquals(1, published)
        val work = checkNotNull(state.begin(10_000))
        assertTrue(state.changed(work, intArrayOf(1, 3), 2, 1))
        assertTrue(state.changed(work, frame.pixels, 1, 2))
        state.publish(work, frame, 10_125)
        state.finish(work)
        assertNull(state.begin(10_324))
        assertNotNull(state.begin(10_325))
    }

    @Test fun disableProtectAndReaderReplacementRejectLatePixelsEvenAfterReopening() {
        state.configure(true)
        val first = checkNotNull(state.begin(0))
        state.configure(false)
        state.configure(true)
        state.publish(first, frame, 250)
        assertNull(state.snapshot().frame)
        assertNull(state.begin(250))
        state.finish(first)
        val second = checkNotNull(state.begin(250))
        state.protect()
        state.publish(second, frame, 450)
        state.finish(second)
        assertEquals("protected", state.snapshot().state)
        assertNull(state.begin(450))
        state.readerChanged()
        val third = checkNotNull(state.begin(450))
        state.readerChanged()
        state.publish(third, frame, 650)
        state.finish(third)
        assertNull(state.snapshot().frame)
        val fourth = checkNotNull(state.begin(650))
        state.observationUnavailable("captureFailed")
        state.publish(fourth, frame, 850)
        assertEquals("unavailable", state.snapshot().state)
        assertNull(state.snapshot().frame)
    }

    @Test fun appDialogWinsWithoutCopyingItsPixelsToAnotherTask() {
        fun viewer(task: Long, kind: BackgroundPreview.ConsumerKind) = BackgroundPreview.Consumer(task, kind) {}
        val overlay = viewer(1, BackgroundPreview.ConsumerKind.OVERLAY)
        val app = viewer(2, BackgroundPreview.ConsumerKind.APP_DIALOG)
        assertEquals(2L, choosePreviewTask(listOf(overlay, app), 1))
        assertEquals(1L, choosePreviewTask(listOf(overlay), 2))
        assertNull(choosePreviewTask(emptyList(), 1))
        val delivery = BackgroundPreviewDelivery()
        delivery.reset(2)
        val pixels = checkNotNull(delivery.accept("frame", 4, 2, 1, frame.jpeg))
        assertSame(pixels, delivery.initial(2))
        assertNull(delivery.initial(1)["imageBytes"])
        assertNull(delivery.placeholder(1, true)["imageBytes"])
        assertNull(delivery.accept("busy", 5, 0, 0, null))
        assertNull(delivery.accept("frame", 4, 2, 1, frame.jpeg))
        assertEquals(4L, delivery.afterSequence)
        assertEquals("unavailable", delivery.failure()?.get("state"))
        assertNull(delivery.failure())
        assertEquals(-1L, delivery.afterSequence)
        assertNotNull(delivery.accept("frame", 4, 2, 1, frame.jpeg))
        val previous = delivery.generation
        delivery.reset(1)
        assertTrue(delivery.generation > previous)
        assertNull(delivery.initial(2)["imageBytes"])
        assertEquals("waiting", delivery.initial(1)["state"])
    }

    @Test fun previewNeverQueuesBehindAnActionAndSealedDisplaysRejectNewWork() {
        val io = BackgroundDisplayIo<Any>()
        val peer = Any()
        val started = CountDownLatch(1)
        val finish = CountDownLatch(1)
        val action = CompletableFuture.runAsync {
            io.call {
                io.startResource(peer, { send -> send(); true }, { it })
                started.countDown()
                check(finish.await(5, SECONDS))
            }
        }
        try {
            assertTrue(started.await(5, SECONDS))
            repeat(1000) { assertNull(io.tryPreview<Unit> { error("competed with an action") }) }
            assertFalse(action.isDone)
        } finally {
            finish.countDown()
            action.get(5, SECONDS)
            io.seal()
            assertTrue(io.release { it === peer })
        }
        assertNull(io.tryPreview<Unit> { error("read after release") })
        assertFalse(io.previewAvailable(peer))
        assertTrue(io.previewClosed())
    }
}
