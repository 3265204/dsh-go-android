package dsh.app.shortcuts

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.os.SystemClock
import android.view.View
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.sin

/** A short, centre-out speech envelope. The recorder supplies levels, never audio samples. */
internal class AssistantVoiceMeter(context: Context, color: Int) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color }
    private val shape = floatArrayOf(0.14f, 0.42f, 0.26f, 0.68f, 0.46f, 1f, 0.57f, 0.82f, 0.32f, 0.47f, 0.15f)
    private val envelope = FloatArray(shape.size / 2 + 1)
    @Volatile private var latest = 0f
    @Volatile private var sampleTime = 0L
    private var lastFrame = 0L
    private var shown = false
    private var animating = false

    init {
        visibility = GONE
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    /** Begin a fresh utterance or hide the meter and discard the envelope. Called on the UI thread. */
    fun setListening(active: Boolean) {
        if (active == (visibility == VISIBLE)) return
        latest = 0f
        envelope.fill(0f)
        visibility = if (active) VISIBLE else GONE
        sync()
    }

    /** Normalized microphone level, safe to publish directly from the recorder thread. */
    fun level(value: Float) {
        latest = if (value.isFinite()) value.coerceIn(0f, 1f) else 0f
        sampleTime = SystemClock.uptimeMillis()
    }

    override fun onVisibilityAggregated(isVisible: Boolean) {
        super.onVisibilityAggregated(isVisible)
        shown = isVisible
        sync()
    }

    override fun onWindowFocusChanged(hasWindowFocus: Boolean) {
        super.onWindowFocusChanged(hasWindowFocus)
        sync()
    }

    override fun onDetachedFromWindow() {
        shown = false
        sync()
        super.onDetachedFromWindow()
    }

    private fun sync() {
        val run = shown && visibility == VISIBLE && hasWindowFocus() && ValueAnimator.areAnimatorsEnabled()
        if (animating == run) return
        animating = run
        if (run) {
            lastFrame = SystemClock.uptimeMillis()
            postOnAnimation(tick)
        } else {
            removeCallbacks(tick)
            invalidate()
        }
    }

    private val tick = object : Runnable {
        override fun run() {
            if (!animating) return
            if (!ValueAnimator.areAnimatorsEnabled()) return sync()
            val now = SystemClock.uptimeMillis()
            val elapsed = (now - lastFrame).coerceIn(1L, 80L)
            lastFrame = now
            val peak = if (now - sampleTime < 150L) latest else 0f
            // A quick attack preserves syllables. Each successive pair follows its inner neighbours.
            val attack = 1f - exp(-elapsed / 36f)
            for (i in envelope.lastIndex downTo 1) envelope[i] += (envelope[i - 1] - envelope[i]) * attack
            val gain = if (peak > envelope[0]) attack else 1f - exp(-elapsed / 115f)
            envelope[0] += (peak - envelope[0]) * gain
            invalidate()
            postOnAnimationDelayed(this, if (envelope[0] < 0.02f) 40L else 16L)
        }
    }

    override fun onDraw(canvas: Canvas) {
        val spacing = width.toFloat() / shape.size
        val radius = spacing * 0.24f
        val centre = height * 0.5f
        val phase = lastFrame % 2400L * (2f * Math.PI.toFloat() / 2400f)
        for (i in shape.indices) {
            val distance = abs(i - shape.size / 2)
            val x = (i + 0.5f) * spacing
            val amplitude = if (animating) {
                val breath = 0.08f + 0.06f * sin(phase - distance * 0.6f)
                breath + envelope[distance] * shape[i] * 0.84f
            } else shape[i] * 0.55f
            val half = radius + (centre - radius) * amplitude
            canvas.drawRoundRect(x - radius, centre - half, x + radius, centre + half, radius, radius, paint)
        }
    }
}
