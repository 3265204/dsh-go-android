package dsh.app.shortcuts

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.graphics.ColorUtils
import dsh.app.R
import dsh.app.i18n.AppStrings
import dsh.app.theme.NativePopupPalette
import kotlin.math.roundToInt

/** Edits a local copy inside the assistant window. Only Done replaces the pending attachment. */
internal class AssistantEditor(
    context: Context,
    private val source: AssistantScreenshot,
    private val finish: (AssistantScreenshot?) -> Unit,
) : LinearLayout(context) {
    private val main = Handler(Looper.getMainLooper())
    private val palette = NativePopupPalette.read(context)
    private val circles = source.marks.toMutableList()
    private val board = Board()
    private var saving = false

    private fun dp(value: Int) = (resources.displayMetrics.density * value).roundToInt()

    private fun label(resource: Int, size: Float, color: Int) = TextView(context).apply {
        text = AppStrings.get(context, resource)
        textSize = size
        setTextColor(color)
        gravity = Gravity.CENTER
        setPadding(dp(10), dp(4), dp(10), dp(4))
    }

    private fun action(resource: Int, onClick: () -> Unit) = label(resource, 16f, palette.accent).apply {
        typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
        minWidth = dp(72)
        minHeight = dp(48)
        setOnClickListener { onClick() }
    }

    private val done = action(R.string.assistant_mark_done, ::save).apply {
        setTextColor(palette.onAccent)
        background = GradientDrawable().apply {
            setColor(palette.accent)
            cornerRadius = dp(24).toFloat()
        }
    }
    private val undo = action(R.string.assistant_mark_undo) {
        circles.removeLastOrNull()
        board.invalidate()
        sync()
    }
    private val hint = label(R.string.assistant_mark_hint, 14f, palette.ink)

    init {
        orientation = VERTICAL
        setPadding(dp(12), dp(6), dp(12), dp(6))
        setBackgroundColor(palette.surface)
        isClickable = true
        isFocusableInTouchMode = true
        addView(LinearLayout(context).apply {
            gravity = Gravity.CENTER_VERTICAL
            addView(action(R.string.assistant_mark_cancel) { finish(null) })
            addView(label(R.string.assistant_mark_title, 18f, palette.ink).apply {
                typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
            }, LayoutParams(0, LayoutParams.WRAP_CONTENT, 1f))
            addView(done)
        })
        addView(board, LayoutParams(LayoutParams.MATCH_PARENT, 0, 1f).apply { topMargin = dp(8) })
        addView(LinearLayout(context).apply {
            gravity = Gravity.CENTER_VERTICAL
            addView(hint, LayoutParams(0, LayoutParams.WRAP_CONTENT, 1f))
            addView(undo)
        })
        sync()
        AssistantCapture.worker.execute {
            val bytes = source.original.bytes
            val image = runCatching { BitmapFactory.decodeByteArray(bytes, 0, bytes.size) }.getOrNull()
            main.post {
                if (!isAttachedToWindow) return@post
                if (image == null) return@post failed()
                board.image = image
                board.invalidate()
                sync()
            }
        }
    }

    private fun failed() {
        saving = false
        hint.text = AppStrings.get(context, R.string.assistant_mark_failed)
        sync()
    }

    private fun sync() {
        undo.isEnabled = !saving && circles.isNotEmpty()
        undo.alpha = if (undo.isEnabled) 1f else .4f
        done.isEnabled = !saving && board.image != null
        done.alpha = if (done.isEnabled) 1f else .5f
    }

    private fun save() {
        if (saving) return
        val image = board.image ?: return
        if (circles == source.marks) return finish(source)
        saving = true
        sync()
        val marks = circles.toList()
        AssistantCapture.worker.execute {
            val result = runCatching { source.marked(image, marks) }.getOrNull()
            main.post {
                if (!isAttachedToWindow) return@post
                if (result == null) failed() else finish(result)
            }
        }
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        if (ValueAnimator.areAnimatorsEnabled()) {
            alpha = 0f
            animate().alpha(1f).setDuration(160).start()
        }
    }

    private inner class Board : View(context) {
        var image: Bitmap? = null
        private val pen = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        private var downX = 0f
        private var downY = 0f
        private var draft: AssistantMark? = null

        init {
            contentDescription = AppStrings.get(context, R.string.assistant_mark_hint)
            setBackgroundColor(ColorUtils.blendARGB(palette.surface, palette.ink, .07f))
        }

        override fun onDraw(canvas: Canvas) {
            val bitmap = image ?: return
            val area = AssistantMarks(bitmap.width, bitmap.height).viewport(width, height)
            canvas.save()
            canvas.clipRect(area.left, area.top, area.right, area.bottom)
            canvas.translate(area.left, area.top)
            canvas.scale((area.right - area.left) / bitmap.width, (area.bottom - area.top) / bitmap.height)
            canvas.drawBitmap(bitmap, null, Rect(0, 0, bitmap.width, bitmap.height), pen)
            fun ring(mark: AssistantMark) = AssistantScreenshot.drawMark(canvas, mark, pen, bitmap.width, bitmap.height)
            circles.forEach { ring(it) }
            draft?.let { ring(it) }
            canvas.restore()
        }

        override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
            draft = null
        }

        override fun onTouchEvent(event: MotionEvent): Boolean {
            val bitmap = image ?: return false
            if (saving) return true
            val action = event.actionMasked
            if (action == MotionEvent.ACTION_CANCEL || event.pointerCount != 1) {
                draft = null
                invalidate()
                return true
            }
            if (action == MotionEvent.ACTION_DOWN) {
                downX = event.x
                downY = event.y
            } else if (draft == null) return true
            val next = AssistantMarks(bitmap.width, bitmap.height).mark(width, height,
                downX, downY, event.x, event.y, dp(22).toFloat()) ?: return true
            if (action == MotionEvent.ACTION_UP) {
                circles += next
                draft = null
                sync()
                performClick()
            } else draft = next
            invalidate()
            return true
        }

        override fun performClick(): Boolean {
            super.performClick()
            return true
        }
    }
}
