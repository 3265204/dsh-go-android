@file:Suppress("DEPRECATION")

package dsh.app.shortcuts

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.test.InstrumentationTestCase
import dsh.app.phone.a11y.Box

/** Exercises the actual JPEG encoder and thumbnail on synthetic pixels, without a screen capture. */
class AssistantScreenshotDeviceTest : InstrumentationTestCase() {
    fun testHighlightSurvivesCompressionAndUndoKeepsMasks() {
        val display = Box(0, 0, 800, 1440)
        val page = AssistantScreen("test.page", display, display, listOf(Box(50, 100, 400, 250)))
        val pixels = Bitmap.createBitmap(display.width, display.height, Bitmap.Config.ARGB_8888)
        pixels.eraseColor(Color.WHITE)
        val source = requireNotNull(AssistantScreenshot.prepare(pixels, page))
        val original = BitmapFactory.decodeByteArray(source.bytes, 0, source.bytes.size)
        val region = requireNotNull(AssistantMarks(800, 1440).mark(400, 800, 100f, 300f, 300f, 500f, 22f))
        val marked = requireNotNull(source.marked(original, listOf(region)))
        val jpeg = BitmapFactory.decodeByteArray(marked.bytes, 0, marked.bytes.size)
        for (image in listOf(jpeg, marked.preview)) {
            fun pixel(x: Int, y: Int) = image.getPixel(x * image.width / 800, y * image.height / 1440)
            assertTrue(Color.red(pixel(120, 160)) < 20)
            assertTrue(Color.green(pixel(400, 720)) > 245)
            val red = (506..534).any { y ->
                val color = pixel(400, y)
                Color.red(color) - Color.green(color) > 60
            }
            assertTrue("Missing upper arc on width " + image.width, red)
        }
        assertEquals(listOf(region), marked.marks)
        assertSame(source, marked.marked(original, emptyList()))
        assertEquals(Color.WHITE, pixels.getPixel(120, 160))
        assertTrue(Color.green(original.getPixel(400, 520)) > 245)
    }
}
