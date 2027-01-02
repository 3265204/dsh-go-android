package dsh.app.shortcuts

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.InsetDrawable
import android.graphics.drawable.RippleDrawable
import android.text.TextUtils
import android.view.Gravity
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.graphics.ColorUtils
import dsh.app.R
import dsh.app.i18n.AppStrings
import dsh.app.theme.NativePopupPalette
import kotlin.math.roundToInt

/** A single optional screenshot for the first question. Selection never invokes a phone tool. */
internal class AssistantScreenRow(context: Context, private val palette: NativePopupPalette) : LinearLayout(context) {
    private fun dp(value: Int) = (resources.displayMetrics.density * value).roundToInt()
    private val preview = ImageView(context).apply {
        scaleType = ImageView.ScaleType.FIT_CENTER
        contentDescription = AppStrings.get(context, R.string.assistant_screen_image)
        tooltipText = contentDescription
        setPadding(dp(2), dp(5), dp(1), dp(6))
        visibility = GONE
    }
    private val label = TextView(context).apply {
        textSize = 14f
        maxLines = 2
        ellipsize = TextUtils.TruncateAt.END
        setPadding(0, 0, dp(4), 0)
    }
    val selectedImage get() = isSelected && preview.visibility == VISIBLE
    private var marked = false

    init {
        gravity = Gravity.CENTER_VERTICAL
        visibility = GONE
        addView(preview, LayoutParams(dp(48), dp(48)))
        addView(label, LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT))
    }

    fun bind(capture: AssistantCapture, automatic: Boolean, edit: () -> Unit, settings: () -> Unit) {
        visibility = VISIBLE
        label.setTextColor(palette.ink)
        label.text = AppStrings.get(context, R.string.assistant_screen_loading)
        capture.listen { image ->
            clear()
            visibility = VISIBLE
            when {
                capture.disabled -> {
                    label.setTextColor(palette.accent)
                    label.text = AppStrings.get(context, R.string.assistant_screen_disabled)
                    setOnClickListener { settings() }
                }
                image == null -> label.text = AppStrings.get(context, R.string.assistant_screen_unavailable)
                else -> {
                    preview.setImageBitmap(image)
                    preview.visibility = VISIBLE
                    preview.setOnClickListener { if (this@AssistantScreenRow.isEnabled) edit() }
                    select(automatic)
                    setOnClickListener { select(!selectedImage) }
                }
            }
        }
    }

    fun edited(result: AssistantScreenshot) {
        marked = result.marks.isNotEmpty()
        preview.setImageBitmap(result.preview)
        select(true)
    }

    private fun select(selected: Boolean) {
        isSelected = selected
        label.setTextColor(if (selected) palette.onAccent else palette.ink)
        label.text = AppStrings.get(context, when {
            !selected -> R.string.assistant_screen_add
            marked -> R.string.assistant_mark_attached
            else -> R.string.assistant_screen_selected
        })
        val shape = GradientDrawable().apply {
            cornerRadius = dp(18).toFloat()
            setColor(if (selected) palette.accent else ColorUtils.blendARGB(palette.surface, palette.accent, .10f))
        }
        background = InsetDrawable(RippleDrawable(
            ColorStateList.valueOf(ColorUtils.setAlphaComponent(palette.accent, 32)), shape, null,
        ), 0, dp(2), 0, dp(4))
        setPadding(0, 0, dp(11), dp(2))
    }

    fun clear() {
        visibility = GONE
        setOnClickListener(null)
        isClickable = false
        background = null
        isSelected = false
        marked = false
        preview.setOnClickListener(null)
        label.setTextColor(palette.ink)
        preview.setImageDrawable(null)
        preview.visibility = GONE
    }
}
