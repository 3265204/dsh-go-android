package dsh.app.phone.a11y

import android.view.accessibility.AccessibilityEvent
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ForegroundInputFenceTest {
    private fun capture(window: Long?, interaction: Long?, driver: Long?) = Capture(
        windows = emptyList(), natives = emptyList(), keyboardShown = false,
        screen = Box(0, 0, 100, 100), packageName = "example.reader",
        ownAppInFront = false, systemInFront = false, truncated = false,
        takenAt = 10L, imageTransitions = window, inputRevision = interaction, driverGeneration = driver,
    )

    @Test fun unchangedScopePermitsNextInputButWindowChangeOrDriverReplacementDoesNot() {
        val windows = MainVisualState(Any())
        val cap = capture(windows.transitions(), 0L, 2L)
        assertTrue(cap.inputCurrent(2L, windows.transitions(), 0L))
        assertFalse(cap.inputCurrent(3L, windows.transitions(), 0L))
        windows.windowChanged()
        assertFalse(cap.inputCurrent(2L, windows.transitions(), 0L))
        assertFalse(capture(null, 0L, 2L).inputCurrent(2L, windows.transitions(), 0L))
    }

    @Test fun scrollingAndEditingRetireQueuedInputButOrdinaryContentRefreshDoesNot() {
        val clock = EventClock { 100L }
        val cap = capture(3L, clock.inputRevision, 2L)
        clock.tick("example.reader", AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED)
        assertTrue(cap.inputCurrent(2L, 3L, clock.inputRevision))
        assertEquals(clock.count, clock.coordinateRevision)
        for (event in listOf(AccessibilityEvent.TYPE_VIEW_SCROLLED, AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED,
            AccessibilityEvent.TYPE_VIEW_TEXT_SELECTION_CHANGED)) {
            val pending = capture(3L, clock.inputRevision, 2L)
            clock.tick("example.reader", event)
            assertFalse(pending.inputCurrent(2L, 3L, clock.inputRevision))
            assertEquals(clock.count, clock.coordinateRevision)
        }
    }
}
