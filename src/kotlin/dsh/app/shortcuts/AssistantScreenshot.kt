package dsh.app.shortcuts

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import dsh.app.phone.a11y.Box
import java.io.ByteArrayOutputStream
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.roundToInt

/** The preview and the outgoing image come from the same cropped, masked pixels. */
internal class AssistantScreenshot(
    val bytes: ByteArray,
    val preview: Bitmap,
    val marks: List<AssistantMark> = emptyList(),
    private val base: AssistantScreenshot? = null,
) {
    val original get() = base ?: this

    /** Always redraw from the masked original, so undo never leaves old rings in the JPEG. */
    fun marked(image: Bitmap, circles: List<AssistantMark>): AssistantScreenshot? {
        if (circles.isEmpty()) return original
        val rendered = image.copy(Bitmap.Config.ARGB_8888, true) ?: return null
        try {
            val canvas = Canvas(rendered)
            val pen = Paint(Paint.ANTI_ALIAS_FLAG)
            for (circle in circles) drawMark(canvas, circle, pen, image.width, image.height)
            return encode(rendered, circles, original)
        } finally {
            rendered.recycle()
        }
    }

    internal data class Region(val crop: Box, val masks: List<Box>)

    companion object {
        /** A provider can downsample its frame. Never map a portrait mask onto a rotated frame. */
        internal fun region(data: AssistantScreen, width: Int, height: Int): Region? {
            if (data.display.isEmpty || width <= 0 || height <= 0) return null
            val sx = width.toDouble() / data.display.width
            val sy = height.toDouble() / data.display.height
            if (abs(sx / sy - 1.0) > .01) return null
            val bounds = Box(0, 0, width, height)
            val crop = with(data.crop) {
                Box(ceil(left * sx).toInt(), ceil(top * sy).toInt(),
                    floor(right * sx).toInt(), floor(bottom * sy).toInt()).intersect(bounds)
            }
            if (crop.isEmpty) return null
            val masks = data.masks.mapNotNull {
                Box(floor(it.left * sx).toInt() - 3, floor(it.top * sy).toInt() - 3,
                    ceil(it.right * sx).toInt() + 3, ceil(it.bottom * sy).toInt() + 3)
                    .intersect(crop).takeUnless { box -> box.isEmpty }
            }
            if (masks.any { it == crop }) return null
            return Region(crop, masks)
        }

        fun prepare(raw: Bitmap, data: AssistantScreen): AssistantScreenshot? {
            val (crop, masks) = region(data, raw.width, raw.height) ?: return null
            val pixels = raw.copy(Bitmap.Config.ARGB_8888, true) ?: return null
            val scale = minOf(1f, 1440f / maxOf(crop.width, crop.height))
            val image = Bitmap.createBitmap((crop.width * scale).roundToInt().coerceAtLeast(1),
                (crop.height * scale).roundToInt().coerceAtLeast(1), Bitmap.Config.ARGB_8888)
            try {
                val canvas = Canvas(pixels)
                val paint = Paint().apply { color = Color.BLACK }
                for (mask in masks) canvas.drawRect(mask.rect(), paint)
                Canvas(image).drawBitmap(pixels, crop.rect(), Rect(0, 0, image.width, image.height),
                    Paint(Paint.FILTER_BITMAP_FLAG))
                return encode(image)
            } finally {
                pixels.recycle()
                image.recycle()
            }
        }

        private fun encode(
            image: Bitmap,
            circles: List<AssistantMark> = emptyList(),
            base: AssistantScreenshot? = null,
        ): AssistantScreenshot? {
            val out = ByteArrayOutputStream()
            if (!image.compress(Bitmap.CompressFormat.JPEG, 85, out) || out.size() !in 1..2_000_000) return null
            val factor = 180f / maxOf(image.width, image.height)
            val w = (image.width * factor).roundToInt().coerceAtLeast(1)
            val h = (image.height * factor).roundToInt().coerceAtLeast(1)
            val thumbnail = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(thumbnail)
            val pen = Paint(Paint.FILTER_BITMAP_FLAG or Paint.ANTI_ALIAS_FLAG)
            canvas.drawBitmap(image, null, Rect(0, 0, w, h), pen)
            // A downsample can miss a thin arc entirely. Keep a minimum stroke in the preview.
            val sx = w.toFloat() / image.width
            val sy = h.toFloat() / image.height
            for (mark in circles) {
                val small = AssistantMark(mark.left * sx, mark.top * sy, mark.right * sx, mark.bottom * sy)
                drawMark(canvas, small, pen, w, h)
            }
            return AssistantScreenshot(out.toByteArray(), thumbnail, circles, base)
        }

        fun drawMark(canvas: Canvas, circle: AssistantMark, pen: Paint, width: Int, height: Int) {
            val line = (minOf(width, height) * .008f).coerceAtLeast(3f)
            pen.style = Paint.Style.STROKE
            pen.strokeWidth = line * 1.65f
            pen.color = Color.WHITE
            canvas.drawOval(circle.left, circle.top, circle.right, circle.bottom, pen)
            pen.strokeWidth = line
            pen.color = Color.rgb(226, 30, 50)
            canvas.drawOval(circle.left, circle.top, circle.right, circle.bottom, pen)
        }

        private fun Box.rect() = Rect(left, top, right, bottom)
    }
}
