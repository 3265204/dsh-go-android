@file:Suppress("DEPRECATION")

package dsh.app.phone

import android.graphics.Bitmap
import android.graphics.BitmapFactory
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
    fun testLocalRecognition() = runSynthetic(30_000, ::verifyFixtures)

    fun testRecognitionBenchmark() = runSynthetic(120_000, ::measureLabels)

    private fun runSynthetic(budget: Long, test: (MlKitLocalOcr) -> Unit) {
        val context = instrumentation.targetContext
        check(context.packageName == "app.littlefish.android.test")
        // Keep the CPU, not the display, awake for this bounded synthetic run.
        val power = context.getSystemService(PowerManager::class.java)
        val cpu = power.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "dsh.test:ocr")
        cpu.acquire(budget)
        try {
            val ocr = MlKitLocalOcr.get(context)
            check(ocr.enabled)
            test(ocr)
        } finally {
            if (cpu.isHeld) cpu.release()
        }
    }

    // Measuring accuracy separately keeps language/model variation out of the 12 required smoke cases.
    private fun measureLabels(ocr: MlKitLocalOcr) {
        val labels = listOf("系统更新", "显示与亮度", "返回主页", "取消", "保存更改", "添加账号",
            "Open Camera", "123456", "搜索联系人", "打开设置")
        for ((index, expected) in labels.withIndex()) {
            val landscape = index % 2 == 0
            val bitmap = Bitmap.createBitmap(if (landscape) 1600 else 720, if (landscape) 720 else 1600,
                Bitmap.Config.ARGB_8888)
            try {
                for (dark in listOf(false, true)) for (size in listOf(16, 18, 20, 22, 24, 28, 32, 42)) {
                    renderFixture(bitmap, dark, size, expected) {}
                    val bytes = ByteArrayOutputStream().use {
                        check(bitmap.compress(Bitmap.CompressFormat.JPEG, 80, it))
                        it.toByteArray()
                    }
                    val frame = checkNotNull(BitmapFactory.decodeByteArray(bytes, 0, bytes.size))
                    try {
                        val start = SystemClock.uptimeMillis()
                        val result = ocr.recognize(frame, start + 2500) { false }
                        val elapsed = SystemClock.uptimeMillis() - start
                        val lines = (result as? LocalOcrResult.Recognized)?.lines.orEmpty()
                        val exact = lines.singleOrNull()?.text?.filterNot(Char::isWhitespace) ==
                            expected.filterNot(Char::isWhitespace)
                        instrumentation.sendStatus(2, Bundle().apply {
                            val key = "${index}_${if (dark) "dark" else "light"}_$size"
                            putString("dndBenchmark", "$key $elapsed ${if (exact) 1 else 0}")
                        })
                    } finally { frame.recycle() }
                }
            } finally { bitmap.recycle() }
        }
    }

    private fun verifyFixtures(ocr: MlKitLocalOcr) {
        val failures = mutableListOf<String>()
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
                        val direct = renderFixture(bitmap, dark, size, "打开设置", ::stage)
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
                        if (!matched) {
                            val reason = when (val text = read.text) {
                                is LocalOcrResult.Failed -> text.reason.name
                                is LocalOcrResult.Unavailable -> text.reason.name
                                is LocalOcrResult.Recognized -> when {
                                    lines.isEmpty() -> "empty"
                                    !visual.hasPoints -> "noPoint"
                                    lines.none { it.text.filterNot(Char::isWhitespace).contains("设置") } -> "textMismatch"
                                    else -> "positionMismatch"
                                }
                            }
                            failures += "$label/$reason"
                            instrumentation.sendStatus(2, Bundle().apply { putString("dndMiss", "$label/$reason") })
                        }
                        assertSame(bytes, read.jpeg)
                    } finally {
                        bitmap.recycle()
                    }
                }
            }
        }
        assertTrue("ocr_" + failures.joinToString(), failures.isEmpty())
    }

    private fun renderFixture(bitmap: Bitmap, dark: Boolean, size: Int, content: String, stage: (String) -> Unit): Boolean {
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
                canvas.drawText(content, 112f, height * .48f, paint)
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
