package dsh.app.shortcuts

import dsh.app.phone.a11y.Box
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class AssistantScreenshotTest {
    private val display = Box(0, 0, 1080, 2340)
    private val frame = AssistantScreen("example.viewer", display, Box(0, 83, 1080, 2201),
        listOf(Box(101, 200, 507, 260), Box(4, 75, 60, 105)))

    @Test fun cropsInwardAndCoversTheEntireFieldOnADownsampledFrame() {
        val region = requireNotNull(AssistantScreenshot.region(frame, 540, 1170))
        assertEquals(Box(0, 42, 540, 1100), region.crop)
        assertEquals(listOf(Box(47, 97, 257, 133), Box(0, 42, 33, 56)), region.masks)
    }

    @Test fun rejectsRotationAndFullyObscuredFrames() {
        assertNull(AssistantScreenshot.region(frame, 2340, 1080))
        assertNull(AssistantScreenshot.region(frame, 0, 2340))
        assertNull(AssistantScreenshot.region(frame.copy(masks = listOf(display)), 1080, 2340))
    }
}
