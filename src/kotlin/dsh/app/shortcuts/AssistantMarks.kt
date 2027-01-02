package dsh.app.shortcuts

import kotlin.math.abs
import kotlin.math.hypot

/** Bounds of an ellipse in image pixels, or of the displayed image for [AssistantMarks.viewport]. */
internal data class AssistantMark(val left: Float, val top: Float, val right: Float, val bottom: Float)

internal class AssistantMarks(val width: Int, val height: Int) {
    /** The FIT_CENTER destination in view pixels. Empty while the view has no size. */
    fun viewport(viewWidth: Int, viewHeight: Int): AssistantMark {
        if (width <= 0 || height <= 0 || viewWidth <= 0 || viewHeight <= 0) return AssistantMark(0f, 0f, 0f, 0f)
        val scale = minOf(viewWidth.toDouble() / width, viewHeight.toDouble() / height)
        val left = ((viewWidth - width * scale) / 2).toFloat().coerceAtLeast(0f)
        val top = ((viewHeight - height * scale) / 2).toFloat().coerceAtLeast(0f)
        return AssistantMark(left, top, viewWidth - left, viewHeight - top)
    }

    /** Convert a view-space tap or drag to the same ellipse on the original image. */
    fun mark(
        viewWidth: Int, viewHeight: Int,
        startX: Float, startY: Float, endX: Float, endY: Float, tapRadius: Float,
    ): AssistantMark? {
        if (!tapRadius.isFinite() || tapRadius <= 0f || !endX.isFinite() || !endY.isFinite()) return null
        val image = viewport(viewWidth, viewHeight)
        val w = image.right - image.left
        val h = image.bottom - image.top
        if (w <= 0f || h <= 0f || startX !in image.left..image.right || startY !in image.top..image.bottom) return null

        val x = endX.coerceIn(image.left, image.right)
        val y = endY.coerceIn(image.top, image.bottom)
        val radius = minOf(tapRadius, w / 2, h / 2)
        val tap = hypot(x - startX, y - startY) <= radius / 4
        val spanX = if (tap) radius * 2 else maxOf(abs(x - startX), radius / 2)
        val spanY = if (tap) radius * 2 else maxOf(abs(y - startY), radius / 2)
        val cx = if (tap) startX else (startX + x) / 2
        val cy = if (tap) startY else (startY + y) / 2

        // Shift a minimum-size oval inward at the edge instead of collapsing it to a line.
        val left = (cx - image.left - spanX / 2).coerceIn(0f, (w - spanX).coerceAtLeast(0f))
        val top = (cy - image.top - spanY / 2).coerceIn(0f, (h - spanY).coerceAtLeast(0f))
        return AssistantMark(
            left / w * width, top / h * height,
            ((left + spanX) / w).coerceAtMost(1f) * width,
            ((top + spanY) / h).coerceAtMost(1f) * height,
        )
    }
}
