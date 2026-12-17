package dsh.app.theme

import android.app.Dialog
import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.os.Build
import android.view.Gravity
import android.view.View
import android.view.Window
import android.view.WindowInsets
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/** The app's Android-owned popup chrome. The caller still owns every action and dismissal. */
internal class NativePopupChrome(private val ctx: Context) {
    private val palette = NativePopupPalette.read(ctx)

    private fun dp(value: Int) = (ctx.resources.displayMetrics.density * value).toInt()

    /** One scroll surface for the whole card, including its actions. Long translations
     * and large fonts may take all available space even without a message body. */
    fun card(availableHeight: () -> Int = ::safeWindowHeight, content: LinearLayout.() -> Unit): View {
        val body = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(20), dp(16), dp(20), dp(16))
            content()
        }
        return object : ScrollView(ctx) {
            override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
                val parentLimit = if (MeasureSpec.getMode(heightMeasureSpec) == MeasureSpec.UNSPECIFIED) null
                    else MeasureSpec.getSize(heightMeasureSpec)
                super.onMeasure(widthMeasureSpec,
                    MeasureSpec.makeMeasureSpec(heightLimit(parentLimit, availableHeight()), MeasureSpec.AT_MOST))
            }
        }.apply {
            addView(body)
            background = GradientDrawable().apply { setColor(palette.surface); cornerRadius = dp(24).toFloat() }
            clipToOutline = true
            filterTouchesWhenObscured = true
        }
    }

    fun heading(text: CharSequence): TextView = TextView(ctx).apply {
        this.text = text
        textSize = 18f
        setTextColor(palette.ink)
        typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
        setPadding(0, 0, 0, dp(10))
        if (Build.VERSION.SDK_INT >= 28) isAccessibilityHeading = true
    }

    fun body(text: CharSequence): TextView = TextView(ctx).apply {
        this.text = text
        textSize = 16f
        setTextColor(palette.ink)
        setLineSpacing(0f, 1.2f)
        setPadding(0, 0, 0, dp(8))
    }

    fun hint(text: CharSequence = ""): TextView = TextView(ctx).apply {
        this.text = text
        textSize = 12f
        setTextColor(palette.ink)
        setPadding(0, 0, 0, dp(4))
    }

    fun action(view: TextView, primary: Boolean): TextView = view.apply {
        val ink = if (primary) palette.onAccent else palette.ink
        val fill = if (primary) palette.accent else palette.surface
        textSize = 15f
        gravity = Gravity.CENTER
        typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
        setTextColor(ink)
        minimumHeight = dp(48)
        minimumWidth = dp(48)
        setPadding(dp(16), dp(10), dp(16), dp(10))
        background = RippleDrawable(
            ColorStateList.valueOf((ink and 0xFFFFFF) or 0x1F000000),
            GradientDrawable().apply {
                cornerRadius = dp(24).toFloat()
                setColor(fill)
                if (!primary) setStroke(dp(1), ink)
            }, null,
        )
    }

    fun actionLayout(gap: Int = 8, bottom: Int = 0) = LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT,
    ).apply { topMargin = dp(gap); bottomMargin = dp(bottom) }

    fun prepareWindow(dialog: Dialog) {
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE)
        dialog.window?.setBackgroundDrawableResource(android.R.color.transparent)
    }

    fun fitWindow(dialog: Dialog) {
        val wm = ctx.getSystemService(WindowManager::class.java)
        val width = if (Build.VERSION.SDK_INT >= 30) {
            val metrics = wm.currentWindowMetrics
            val bars = metrics.windowInsets.getInsetsIgnoringVisibility(WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout())
            metrics.bounds.width() - bars.left - bars.right
        } else ctx.resources.displayMetrics.widthPixels
        dialog.window?.setLayout((width - dp(24)).coerceIn(1, dp(MAX_WIDTH_DP)), WindowManager.LayoutParams.WRAP_CONTENT)
    }

    private fun safeWindowHeight(): Int {
        val wm = ctx.getSystemService(WindowManager::class.java)
        val reports = if (Build.VERSION.SDK_INT >= 30) {
            val metrics = wm.currentWindowMetrics
            val bars = metrics.windowInsets.getInsetsIgnoringVisibility(WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout())
            val keyboard = metrics.windowInsets.getInsets(WindowInsets.Type.ime())
            val bottom = metrics.bounds.height() - bars.bottom
            val keyboardTop = (metrics.bounds.height() - keyboard.bottom).takeIf { keyboard.bottom > 0 }
            popupBottom(bottom, bars.top, keyboardTop, dp(120)) - bars.top
        } else ctx.resources.displayMetrics.heightPixels
        return reports - dp(24)
    }

    companion object {
        const val MAX_WIDTH_DP = 472

        /** Prefer space above the keyboard, but keep the prompt operable when
         * the keyboard leaves only a sliver (e.g. a short landscape screen). */
        internal fun popupBottom(safeBottom: Int, safeTop: Int, keyboardTop: Int?, minRoom: Int): Int {
            val aboveKeyboard = minOf(safeBottom, keyboardTop ?: safeBottom)
            return if (aboveKeyboard - safeTop >= minRoom) aboveKeyboard else safeBottom
        }

        /** Don't interpret a stale larger display report as room outside the placed window. */
        internal fun heightLimit(parentLimit: Int?, visibleWindow: Int): Int =
            minOf(parentLimit ?: Int.MAX_VALUE, visibleWindow.coerceAtLeast(1)).coerceAtLeast(0)
    }
}
