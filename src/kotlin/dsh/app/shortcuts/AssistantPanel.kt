package dsh.app.shortcuts

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.InsetDrawable
import android.graphics.drawable.RippleDrawable
import android.text.InputType
import android.text.TextUtils
import android.view.Gravity
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputConnection
import android.view.inputmethod.InputMethodManager
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.ImageButton
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.graphics.ColorUtils
import androidx.core.widget.doAfterTextChanged
import dsh.app.R
import dsh.app.i18n.AppStrings
import dsh.app.theme.NativePopupPalette
import kotlin.math.roundToInt

/** Bottom card in the system assistant activity. The host owns the conversation and all actions. */
internal class AssistantPanel(
    context: Context,
    onDismiss: () -> Unit,
    onExpand: () -> Unit,
    private val onSend: (String) -> Unit,
    onDictate: (() -> Unit)?,
    onStop: () -> Unit,
) : FrameLayout(context) {
    private val palette = NativePopupPalette.read(context)
    private val muted = ColorUtils.blendARGB(palette.surface, palette.ink, 0.72f)
    private var busy = false
    private var dictating = false
    private var canStop = false
    private var showKeyboard = false

    private fun dp(value: Int) = (resources.displayMetrics.density * value).roundToInt()

    private fun rounded(color: Int, radius: Int) = GradientDrawable().apply {
        setColor(color)
        cornerRadius = dp(radius).toFloat()
    }

    private fun button(icon: Int, label: Int, action: () -> Unit) = ImageButton(context).apply {
        layoutParams = LinearLayout.LayoutParams(dp(48), dp(48))
        setImageResource(icon)
        imageTintList = ColorStateList.valueOf(muted)
        contentDescription = AppStrings.get(context, label)
        background = RippleDrawable(
            ColorStateList.valueOf(ColorUtils.setAlphaComponent(palette.ink, 30)),
            null, rounded(Color.WHITE, 24),
        )
        setPadding(0, 0, 0, 0)
        setOnClickListener { action() }
    }

    private val actions = LinearLayout(context).apply {
        addView(button(R.drawable.ic_assist_expand, R.string.assistant_expand, onExpand))
        addView(button(R.drawable.ic_assist_close, R.string.assistant_close, onDismiss))
    }
    private val meter = AssistantVoiceMeter(context, palette.accent)
    private val header = LinearLayout(context).apply {
        gravity = Gravity.CENTER_VERTICAL
        setPadding(dp(10), 0, 0, 0)
        addView(ImageView(context).apply {
            setImageResource(R.drawable.ic_stat_dsh)
            imageTintList = ColorStateList.valueOf(palette.accent)
        }, dp(28), dp(28))
        addView(TextView(context).apply {
            text = AppStrings.get(context, R.string.assistant_title)
            textSize = 18f
            typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
            setTextColor(palette.ink)
            setPadding(dp(9), 0, 0, 0)
        }, LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f))
        addView(meter, dp(64), dp(26))
        addView(actions)
    }

    private val question = TextView(context).apply {
        textSize = 15f
        setTextColor(palette.ink)
        background = rounded(ColorUtils.blendARGB(palette.surface, palette.accent, 0.13f), 18)
        setPadding(dp(14), dp(8), dp(14), dp(8))
        visibility = GONE
    }
    private val answer = TextView(context).apply {
        textSize = 16f
        setTextColor(palette.ink)
        setTextIsSelectable(true)
        setLineSpacing(0f, 1.2f)
        setPadding(0, dp(10), 0, dp(6))
        visibility = GONE
    }
    private val notice = TextView(context).apply {
        textSize = 14f
        setTextColor(muted)
        setPadding(0, dp(6), 0, dp(4))
        accessibilityLiveRegion = ACCESSIBILITY_LIVE_REGION_POLITE
        visibility = GONE
    }
    private val transcript = ScrollView(context).apply {
        addView(LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(10), dp(4), dp(10), dp(8))
            addView(question, LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply { gravity = Gravity.END })
            addView(answer)
            addView(notice)
        })
        visibility = GONE
    }

    private val input = object : EditText(context) {
        override fun onCreateInputConnection(outAttrs: EditorInfo): InputConnection? {
            val connection = super.onCreateInputConnection(outAttrs)
            // TextView suppresses the IME's send key on multiline inputs by default.
            outAttrs.imeOptions = outAttrs.imeOptions and EditorInfo.IME_FLAG_NO_ENTER_ACTION.inv()
            return connection
        }
    }.apply {
        background = null
        textSize = 16f
        setTextColor(palette.ink)
        setHintTextColor(muted)
        hint = AppStrings.get(context, R.string.assistant_ask)
        setPadding(dp(16), dp(10), dp(6), dp(10))
        gravity = Gravity.CENTER_VERTICAL or Gravity.START
        minHeight = dp(48)
        inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_MULTI_LINE or InputType.TYPE_TEXT_FLAG_CAP_SENTENCES
        imeOptions = EditorInfo.IME_ACTION_SEND or EditorInfo.IME_FLAG_NO_EXTRACT_UI or EditorInfo.IME_FLAG_NO_FULLSCREEN
        setOnEditorActionListener { _, action, _ ->
            if (action != EditorInfo.IME_ACTION_SEND) false else {
                send()
                true
            }
        }
    }
    private val submit = button(R.drawable.ic_assist_send, R.string.overlay_send) {
        if (!busy) send() else if (canStop) onStop()
    }.apply {
        imageTintList = ColorStateList.valueOf(palette.onAccent)
        val ripple = ColorStateList.valueOf(ColorUtils.setAlphaComponent(palette.onAccent, 40))
        background = InsetDrawable(RippleDrawable(ripple, rounded(palette.accent, 20), null), dp(4))
    }
    private val mic = onDictate?.let { button(R.drawable.ic_assist_mic, R.string.assistant_mic, it) }
    private val composer = LinearLayout(context).apply {
        gravity = Gravity.BOTTOM
        background = rounded(ColorUtils.blendARGB(palette.surface, palette.ink, 0.06f), 24)
        addView(input, LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f))
        mic?.let { addView(it) }
        addView(submit)
    }
    private val screenRow = AssistantScreenRow(context, palette)
    private var hasScreen = false
    val attachScreen get() = screenRow.visibility == VISIBLE && screenRow.selectedImage

    fun bindScreen(capture: AssistantCapture, automatic: Boolean, edit: () -> Unit, settings: () -> Unit) {
        hasScreen = true
        screenRow.bind(capture, automatic, edit, settings)
    }

    fun edited(result: AssistantScreenshot) = screenRow.edited(result)

    fun clearScreen() {
        hasScreen = false
        screenRow.clear()
    }

    private val card = LinearLayout(context).apply {
        orientation = LinearLayout.VERTICAL
        background = rounded(palette.surface, 28)
        elevation = dp(6).toFloat()
        setPadding(dp(10), dp(6), dp(10), dp(10))
        isClickable = true
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
        addView(header)
        addView(transcript, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT, 1f))
        addView(screenRow, LinearLayout.LayoutParams(WRAP_CONTENT, dp(52)).apply {
            marginStart = dp(5)
            bottomMargin = dp(4)
        })
        addView(composer)
    }

    val motion = AssistantMotion(this, card)

    init {
        setOnClickListener { onDismiss() }
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
        addView(card, LayoutParams(MATCH_PARENT, WRAP_CONTENT, Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL).apply {
            bottomMargin = dp(8)
        })
        input.doAfterTextChanged { syncSubmit() }
        syncSubmit()
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val height = MeasureSpec.getSize(heightMeasureSpec)
        val params = card.layoutParams as LayoutParams
        params.width = (MeasureSpec.getSize(widthMeasureSpec) - dp(24)).coerceIn(1, dp(560))
        params.topMargin = maxOf(dp(8), height - dp(560))
        // With a landscape keyboard, share the input row instead of losing the reply or the controls.
        val compact = height < dp(192)
        // Never silently attach a snapshot if the controls do not fit above a landscape keyboard.
        screenRow.visibility = if (hasScreen && !compact) VISIBLE else GONE
        val controls = if (compact) composer else header
        if (actions.parent !== controls) {
            (actions.parent as LinearLayout).removeView(actions)
            controls.addView(actions)
            header.visibility = if (compact) GONE else VISIBLE
        }
        val lines = when {
            compact -> 1
            height < dp(300) -> 2
            else -> 4
        }
        if (input.maxLines != lines) input.maxLines = lines
        super.onMeasure(widthMeasureSpec, heightMeasureSpec)
    }

    /** The editable draft is independent of streamed replies. */
    var draft: String
        get() = input.text.toString()
        set(value) {
            input.setText(value)
            input.setSelection(input.length())
        }

    /** Called by the host once the submitted text is accepted. */
    fun clearInput() = input.text.clear()

    /** Ask for the keyboard once, even when launched before the window gains focus. */
    fun focusInput() {
        input.requestFocus()
        showKeyboard = true
        if (hasWindowFocus()) openKeyboard()
    }

    override fun onWindowFocusChanged(hasWindowFocus: Boolean) {
        super.onWindowFocusChanged(hasWindowFocus)
        if (hasWindowFocus && !motion.closing) {
            motion.enter()
            if (showKeyboard) openKeyboard()
        }
    }

    private fun openKeyboard() {
        showKeyboard = false
        input.post {
            if (!motion.closing && input.hasWindowFocus()) {
                context.getSystemService(InputMethodManager::class.java)?.showSoftInput(input, 0)
            }
        }
    }

    private fun send() {
        if (busy || dictating || input.text.isBlank()) return
        onSend(draft.trim())
        context.getSystemService(InputMethodManager::class.java)?.hideSoftInputFromWindow(input.windowToken, 0)
    }

    private fun syncSubmit() {
        screenRow.isEnabled = !busy
        mic?.visibility = if (busy) GONE else VISIBLE
        submit.isEnabled = if (busy) canStop else !dictating && input.text.isNotBlank()
        submit.alpha = if (submit.isEnabled) 1f else 0.45f
    }

    fun voiceLevel(value: Float) = meter.level(value)

    /** Voice results go into the editable text. They never trigger the send action. */
    fun voiceStatus(status: String = "", listening: Boolean = false, decoding: Boolean = false) {
        dictating = listening || decoding
        meter.setListening(listening)
        mic?.apply {
            isEnabled = !decoding
            setImageResource(if (listening) R.drawable.ic_assist_stop else R.drawable.ic_assist_mic)
            contentDescription = AppStrings.get(context, if (listening) R.string.assistant_end_voice else R.string.assistant_mic)
            imageTintList = ColorStateList.valueOf(if (listening) palette.accent else muted)
        }
        notice.showText(status)
        transcript.visibility = if (question.text.isEmpty() && answer.text.isEmpty() && status.isEmpty()) GONE else VISIBLE
        if (status.isNotEmpty()) transcript.post { transcript.scrollTo(0, transcript.getChildAt(0).height) }
        syncSubmit()
    }

    fun insertDictation(text: String) {
        val cursor = input.selectionEnd.takeIf { it in 0..input.length() } ?: input.length()
        input.text.insert(cursor, text)
        input.setSelection(cursor + text.length)
        if (isShown) focusInput()
    }

    /** Show the latest turn and keep following it unless the reader has scrolled back. */
    fun render(prompt: String, reply: String, status: String, busy: Boolean, canStop: Boolean) {
        if (question.text.isEmpty() != prompt.isEmpty()) {
            val hint = if (prompt.isEmpty()) R.string.assistant_ask else R.string.assistant_follow_up
            input.hint = AppStrings.get(context, hint)
        }
        val follow = !transcript.canScrollVertically(1) || !TextUtils.equals(question.text, prompt)
        question.showText(prompt)
        answer.showText(reply)
        notice.showText(status)
        transcript.visibility = if (prompt.isEmpty() && reply.isEmpty() && status.isEmpty()) GONE else VISIBLE
        if (follow) transcript.post { transcript.scrollTo(0, transcript.getChildAt(0).height) }
        if (this.busy != busy || this.canStop != canStop) {
            val (icon, label) = when {
                !busy -> R.drawable.ic_assist_send to R.string.overlay_send
                canStop -> R.drawable.ic_assist_stop to R.string.overlay_stop
                else -> R.drawable.ic_stat_dsh to R.string.assistant_working
            }
            submit.setImageResource(icon)
            submit.contentDescription = AppStrings.get(context, label)
        }
        this.busy = busy
        this.canStop = canStop
        syncSubmit()
    }

    private fun TextView.showText(value: String) {
        if (!TextUtils.equals(text, value)) text = value
        visibility = if (value.isEmpty()) GONE else VISIBLE
    }
}
