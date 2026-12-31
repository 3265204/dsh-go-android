@file:Suppress("DEPRECATION")

package dsh.app.phone

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.Paint
import android.graphics.PixelFormat
import android.media.ImageReader
import android.os.Bundle
import android.os.PowerManager
import android.os.SystemClock
import android.test.InstrumentationTestCase
import dsh.app.phone.a11y.ImageGeometry
import dsh.app.phone.a11y.LocalOcrResult
import dsh.app.phone.a11y.LocalOcrVisual
import dsh.app.phone.a11y.MlKitLocalOcr
import dsh.app.phone.a11y.ScreenFrameContent
import dsh.app.phone.background.BackgroundCoordinateImage
import dsh.app.phone.background.BackgroundLocalOcr
import dsh.app.phone.background.BackgroundRgba
import java.io.ByteArrayOutputStream

/** Only synthetic pixels are admitted. Neither images nor OCR text leave the test process. */
class DndScreenshotTest : InstrumentationTestCase() {
    fun testLocalRecognition() {
        val context = instrumentation.targetContext
        check(context.packageName == "dsh.go.android.test")
        // Keep the CPU, not the display, awake for this bounded synthetic run.
        val power = context.getSystemService(PowerManager::class.java)
        val cpu = power.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "dsh.test:ocr")
        cpu.acquire(30_000)
        try {
            verifyFixtures(MlKitLocalOcr.get(context))
        } finally {
            if (cpu.isHeld) cpu.release()
        }
    }

    private fun verifyFixtures(ocr: MlKitLocalOcr) {
        check(ocr.enabled)
        for (landscape in listOf(false, true)) {
            val width = if (landscape) 1600 else 720
            val height = if (landscape) 720 else 1600
            val receipt = BackgroundCoordinateImage.Receipt("fixture", width, height)
            for (dark in listOf(false, true)) {
                for (size in listOf(42, 22, 16)) {
                    val label = "${width}_${if (dark) "dark" else "light"}_$size"
                    fun stage(step: String) = instrumentation.sendStatus(2, Bundle().apply {
                        putString("dndStage", "$label/$step")
                    })
                    stage("render")
                    val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                    try {
                        val direct = renderFixture(bitmap, dark, size, ::stage)
                        stage("filter")
                        for (background in listOf(false, true)) {
                            val blank = ScreenFrameContent.isBlank(width, height, background) { y, row ->
                                bitmap.getPixels(row, 0, width, 0, y, width, 1)
                            }
                            assertFalse("filtered_$label", blank)
                        }
                        stage("encode")
                        val output = ByteArrayOutputStream()
                        check(bitmap.compress(Bitmap.CompressFormat.JPEG, 80, output))
                        val bytes = output.toByteArray()
                        stage("recognize")
                        val started = SystemClock.uptimeMillis()
                        val read = BackgroundLocalOcr.read(bytes, receipt, ocr, started + 2500) { false }
                        val elapsed = SystemClock.uptimeMillis() - started
                        stage("geometry")
                        val lines = (read.text as? LocalOcrResult.Recognized)?.lines.orEmpty()
                        val visual = LocalOcrVisual.format(read.text, width, height, VisualBounds(0, 0, width, height),
                            ImageGeometry(0, 0, 1f, 1f, width, height))
                        val matched = visual.hasPoints && lines.any {
                            it.text.filterNot(Char::isWhitespace).contains("设置") &&
                                it.left < 112 + size * 4 && it.right > 112 &&
                                it.top < height * .48f && it.bottom > height * .48f - size
                        }
                        instrumentation.sendStatus(2, Bundle().apply {
                            putString("dndOcr", "$label $elapsed ${if (matched) 1 else 0}")
                            putString("dndRgba", if (direct) "borrowed" else "packed")
                        })
                        assertTrue("ocr_$label", matched)
                        assertSame(bytes, read.jpeg)
                    } finally {
                        bitmap.recycle()
                    }
                }
            }
        }
    }

    private fun renderFixture(bitmap: Bitmap, dark: Boolean, size: Int, stage: (String) -> Unit): Boolean {
        val width = bitmap.width
        val height = bitmap.height
        ImageReader.newInstance(width, height, PixelFormat.RGBA_8888, 2).use { reader ->
            val surface = reader.surface
            val canvas = surface.lockCanvas(null)
            try {
                canvas.drawColor(if (dark) Color.BLACK else Color.WHITE)
                val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = if (dark) Color.WHITE else Color.BLACK
                    textSize = size.toFloat()
                }
                canvas.drawText("打开设置", 112f, height * .48f, paint)
            } finally {
                surface.unlockCanvasAndPost(canvas)
            }
            stage("acquire")
            val deadline = SystemClock.uptimeMillis() + 500
            var image = reader.acquireLatestImage()
            while (image == null && SystemClock.uptimeMillis() < deadline) {
                SystemClock.sleep(5)
                image = reader.acquireLatestImage()
            }
            checkNotNull(image).use {
                val plane = it.planes.single()
                fun read(retain: Boolean) = checkNotNull(BackgroundRgba.pack(plane.buffer,
                    width, height, plane.pixelStride, plane.rowStride, retain))
                stage("pixels")
                val pixels = read(false)
                val copy = ByteArray(pixels.remaining())
                pixels.duplicate().get(copy)
                check(copy.contentEquals(read(true).array()))
                bitmap.copyPixelsFromBuffer(pixels)
                return pixels.isDirect
            }
        }
    }
}
