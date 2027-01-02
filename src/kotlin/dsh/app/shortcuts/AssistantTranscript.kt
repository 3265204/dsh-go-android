package dsh.app.shortcuts

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.drawable.GradientDrawable
import android.view.Gravity
import android.view.MotionEvent
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.animation.PathInterpolator
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.graphics.ColorUtils
import dsh.app.theme.NativePopupPalette
import java.util.concurrent.Executor
import kotlin.math.roundToInt

/** Window-local display of accepted turns. The host keeps the actual conversation. */
internal class AssistantTranscript(
    context: Context,
    private val palette: NativePopupPalette,
    private val muted: Int,
    onPage: (String) -> Unit,
    worker: Executor = AssistantMarkdown.worker,
) : ScrollView(context) {
    private fun dp(value: Int) = (resources.displayMetrics.density * value).roundToInt()

    private val rows = LinearLayout(context).apply {
        orientation = LinearLayout.VERTICAL
        setPadding(dp(10), dp(4), dp(10), dp(8))
    }
    private val notice = TextView(context).apply {
        textSize = 14f
        setTextColor(muted)
        setPadding(0, dp(6), 0, dp(4))
        accessibilityLiveRegion = ACCESSIBILITY_LIVE_REGION_POLITE
        visibility = GONE
    }
    private val markdown = AssistantMarkdown(context, palette, onPage, worker)
    private var answer: AssistantAnswer? = null
    private val glide = PathInterpolator(.32f, .72f, 0f, 1f)
    private var scroll: ValueAnimator? = null
    private var destination = 0
    private var followNewTurn = false
    private var touching = false

    init {
        rows.addView(notice)
        addView(rows)
        isVerticalFadingEdgeEnabled = true
        setFadingEdgeLength(dp(32))
        visibility = GONE
    }

    // Only fade the history that has actually scrolled underneath the header.
    override fun getSolidColor(): Int = palette.surface
    override fun getBottomFadingEdgeStrength() = 0f

    /** Null reply means a status update, including the wait for a follow-up to be accepted. */
    fun update(newQuestion: String?, reply: String?, status: String, onNotice: (() -> Unit)? = null) {
        if (newQuestion != null) {
            followNewTurn = true
            val question = TextView(context).apply {
                text = newQuestion
                textSize = 15f
                setTextColor(palette.ink)
                background = GradientDrawable().apply {
                    setColor(ColorUtils.blendARGB(palette.surface, palette.accent, .13f))
                    cornerRadius = dp(18).toFloat()
                }
                setPadding(dp(14), dp(8), dp(14), dp(8))
            }
            rows.addView(question, rows.childCount - 1, LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply {
                gravity = Gravity.END
                if (answer != null) topMargin = dp(8)
            })
            answer = AssistantAnswer(context, markdown).apply {
                textSize = 16f
                setTextColor(palette.ink)
                setLinkTextColor(palette.accent)
                setTextIsSelectable(true)
                setLineSpacing(0f, 1.2f)
                setPadding(0, dp(10), 0, dp(6))
                visibility = GONE
                rows.addView(this, rows.childCount - 1)
            }
        }
        if (reply != null) answer?.showReply(reply)
        if (notice.text != status || onNotice != null || notice.isClickable) {
            notice.text = status
            notice.visibility = if (status.isEmpty()) GONE else VISIBLE
            notice.setTextColor(if (onNotice == null) muted else palette.accent)
            notice.minHeight = if (onNotice == null) 0 else dp(48)
            notice.setOnClickListener(onNotice?.let { action -> OnClickListener { action() } })
            notice.isClickable = onNotice != null
        }
        visibility = if (answer == null && status.isEmpty()) GONE else VISIBLE
    }

    override fun onLayout(changed: Boolean, l: Int, t: Int, r: Int, b: Int) {
        // The viewport already has its new height here, so compare with the previous scroll limit.
        val follow = followNewTurn || (!touching && (scroll?.isRunning == true || scrollY >= destination - 1))
        followNewTurn = false
        super.onLayout(changed, l, t, r, b)
        val end = (rows.height - height).coerceAtLeast(0)
        if (end == destination && scroll?.isRunning == true) return
        scroll?.cancel()
        destination = end
        if (!follow || scrollY == end) return
        if (!ValueAnimator.areAnimatorsEnabled() || !isShown) return scrollTo(0, end)
        // Retarget from the visible offset only when another line actually changes the extent.
        scroll = ValueAnimator.ofInt(scrollY, end).apply {
            duration = 240
            interpolator = glide
            addUpdateListener { scrollTo(0, it.animatedValue as Int) }
            start()
        }
    }

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                touching = true
                scroll?.cancel()
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> touching = false
        }
        return super.dispatchTouchEvent(event)
    }

    override fun onDetachedFromWindow() {
        scroll?.cancel()
        super.onDetachedFromWindow()
    }
}
