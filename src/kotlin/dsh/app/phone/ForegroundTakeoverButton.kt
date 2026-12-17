package dsh.app.phone

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.util.TypedValue
import android.view.MotionEvent
import android.view.accessibility.AccessibilityNodeInfo
import dsh.app.R
import dsh.app.i18n.AppStrings

/** Revoke this presentation's owner with an ordinary user click, never a hold. */
internal class ForegroundTakeoverButton(
    context: Context,
    dark: Boolean,
    compact: Boolean = false,
) : PhonePromptUi.PromptButton(context, armedAt = 0L, live = { true }) {
    private var ownerKey: Any? = null
    private var pressedOwner: Any? = null
    private var takeover: (() -> Boolean)? = null

    private fun dp(value: Int) = (value * resources.displayMetrics.density).toInt()

    init {
        val danger = if (dark) 0xFFE69089.toInt() else 0xFFA54743.toInt()
        text = AppStrings.get(context, R.string.phone_prompt_takeover)
        contentDescription = AppStrings.get(context, R.string.phone_prompt_takeover_hint)
        textSize = if (compact) 12f else 14f
        setTextColor(danger)
        typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
        minimumHeight = dp(48)
        minimumWidth = dp(48)
        setPadding(dp(if (compact) 4 else 16), dp(if (compact) 0 else 10),
            dp(if (compact) 4 else 16), dp(if (compact) 0 else 10))
        if (compact) {
            maxLines = 2
            setAutoSizeTextTypeUniformWithConfiguration(11, 24, 1, TypedValue.COMPLEX_UNIT_DIP)
        }
        background = RippleDrawable(ColorStateList.valueOf((danger and 0xFFFFFF) or 0x29000000),
            GradientDrawable().apply {
                setColor((danger and 0xFFFFFF) or 0x1F000000)
                cornerRadius = dp(24).toFloat()
            }, null)
        setOnClickListener {
            if (takeover?.invoke() != true) {
                announceForAccessibility(AppStrings.get(context, R.string.overlay_control_rejected))
            }
        }
    }

    fun bind(key: Any?, next: (() -> Boolean)?) {
        if (key != ownerKey || next == null) {
            // A queued Android click must never adopt the callback of the next task.
            cancelPendingInputEvents()
            isPressed = false
        }
        ownerKey = key
        takeover = next
        visibility = if (next == null) GONE else VISIBLE
    }

    override fun dispatchTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> pressedOwner = ownerKey
            MotionEvent.ACTION_CANCEL -> pressedOwner = null
            MotionEvent.ACTION_UP -> if (pressedOwner != ownerKey) {
                pressedOwner = null
                isPressed = false
                return true
            }
        }
        return super.dispatchTouchEvent(event)
    }

    override fun performClick(): Boolean {
        val stale = pressedOwner != null && pressedOwner != ownerKey
        pressedOwner = null
        if (stale || takeover == null || !isShown || !isAttachedToWindow) return false
        return super.performClick()
    }

    override fun onInitializeAccessibilityNodeInfo(info: AccessibilityNodeInfo) {
        super.onInitializeAccessibilityNodeInfo(info)
        info.className = "android.widget.Button"
    }
}
