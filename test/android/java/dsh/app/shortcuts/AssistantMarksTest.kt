package dsh.app.shortcuts

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class AssistantMarksTest {
    private val landscape = AssistantMarks(800, 400)
    private val portrait = AssistantMarks(400, 800)

    private fun assertBounds(expected: AssistantMark, value: AssistantMark?) {
        val actual = requireNotNull(value)
        assertEquals(expected.left, actual.left, .001f)
        assertEquals(expected.top, actual.top, .001f)
        assertEquals(expected.right, actual.right, .001f)
        assertEquals(expected.bottom, actual.bottom, .001f)
    }

    @Test fun centersBothOrientationsIncludingWhenEnlarging() {
        assertBounds(AssistantMark(0f, 50f, 200f, 150f), landscape.viewport(200, 200))
        assertBounds(AssistantMark(50f, 0f, 150f, 200f), portrait.viewport(200, 200))
        assertBounds(AssistantMark(0f, 100f, 1600f, 900f), landscape.viewport(1600, 1000))
        assertBounds(AssistantMark(0f, 0f, 0f, 0f), landscape.viewport(0, 100))
    }

    @Test fun ignoresGesturesStartingInLetterboxingAndInvalidInputs() {
        assertNull(landscape.mark(200, 200, 20f, 49f, 30f, 80f, 20f))
        assertNull(portrait.mark(200, 200, 151f, 50f, 110f, 50f, 20f))
        assertNull(landscape.mark(0, 0, 0f, 0f, 0f, 0f, 20f))
        assertNull(landscape.mark(200, 200, Float.NaN, 90f, 90f, 90f, 20f))
        assertNull(landscape.mark(200, 200, 90f, 90f, 100f, Float.POSITIVE_INFINITY, 20f))
        assertNull(landscape.mark(200, 200, 90f, 90f, 90f, 90f, 0f))
    }

    @Test fun aTapToleratesJitterAndKeepsItsDiameterAtTheEdges() {
        assertBounds(AssistantMark(320f, 120f, 480f, 280f), landscape.mark(200, 200, 100f, 100f, 102f, 99f, 20f))
        assertBounds(AssistantMark(0f, 0f, 160f, 160f), landscape.mark(200, 200, 1f, 51f, 1f, 51f, 20f))
        assertBounds(AssistantMark(240f, 640f, 400f, 800f), portrait.mark(200, 200, 150f, 200f, 150f, 200f, 20f))
        assertBounds(AssistantMark(200f, 0f, 600f, 400f), landscape.mark(200, 200, 100f, 100f, 100f, 100f, 500f))
    }

    @Test fun dragDirectionDoesNotChangeBoundsAndEndpointsClipToTheImage() {
        val box = AssistantMark(80f, 120f, 600f, 320f)
        assertBounds(box, landscape.mark(200, 200, 20f, 80f, 150f, 130f, 20f))
        assertBounds(box, landscape.mark(200, 200, 150f, 130f, 20f, 80f, 20f))
        assertBounds(AssistantMark(120f, 0f, 400f, 600f), portrait.mark(200, 200, 80f, 150f, 300f, -100f, 20f))
    }

    @Test fun horizontalAndVerticalDragsKeepAVisibleMinorAxis() {
        assertBounds(AssistantMark(80f, 180f, 720f, 220f), landscape.mark(200, 200, 20f, 99f, 180f, 101f, 20f))
        assertBounds(AssistantMark(360f, 40f, 400f, 760f), portrait.mark(200, 200, 149f, 10f, 149f, 190f, 20f))
    }

    @Test fun identicalImageCoordinatesSurviveAChangeOfViewSize() {
        val marks = AssistantMarks(1080, 2340)
        fun inView(width: Int, height: Int): AssistantMark {
            val box = marks.viewport(width, height)
            fun x(f: Float) = box.left + f * (box.right - box.left)
            fun y(f: Float) = box.top + f * (box.bottom - box.top)
            return requireNotNull(marks.mark(width, height, x(.2f), y(.1f), x(.8f), y(.6f), 18f))
        }
        assertBounds(inView(393, 710), inView(845, 340))
    }
}
