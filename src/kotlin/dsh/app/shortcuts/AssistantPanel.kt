package dsh.app.shortcuts

import android.animation.ValueAnimator
import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.Rect
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.InsetDrawable
import android.graphics.drawable.RippleDrawable
import android.text.InputType
import android.view.Gravity
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.animation.PathInterpolator
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputConnection
import android.view.inputmethod.InputMethodManager
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.ImageButton
import android.widget.ImageView
import android.widget.LinearLayout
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
    onPage: (String) -> Unit,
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

    private val transcript = AssistantTranscript(context, palette, muted, onPage)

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
    private val revealCurve = PathInterpolator(.32f, .72f, 0f, 1f)
    private val revealClip = Rect()
    private var resize: ValueAnimator? = null
    private var targetHeight = 0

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

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        val from = card.height
        super.onLayout(changed, left, top, right, bottom)
        val target = card.measuredHeight
        val reflow = targetHeight != target
        targetHeight = target
        // The IME owns viewport changes. Only animate rows added or removed inside a stable panel.
        if (changed || motion.closing || !isShown || !ValueAnimator.areAnimatorsEnabled()) {
            resize?.cancel()
            reveal(target)
        } else if (reflow) {
            resize?.cancel()
            val start = maxOf(from, target - if (transcript.visibility == VISIBLE) transcript.height else 0)
            reveal(start)
            if (start == target) return
            resize = ValueAnimator.ofInt(start, target).apply {
                duration = 240
                interpolator = revealCurve
                addUpdateListener { reveal(it.animatedValue as Int) }
                start()
            }
        } else if (resize?.isRunning == true) {
            // Text can reflow without adding a line. Continue from the actual displayed bounds.
            reveal(from)
        }
    }

    // Pin the composer while revealing the measured text. No scaling or per-frame text layout.
    private fun reveal(height: Int) {
        val offset = targetHeight - height
        card.top = card.bottom - height
        screenRow.translationY = -offset.toFloat()
        composer.translationY = -offset.toFloat()
        transcript.clipBounds = if (offset > 0) {
            revealClip.set(0, 0, transcript.width, (transcript.height - offset).coerceAtLeast(0))
            revealClip
        } else null
    }

    override fun onDetachedFromWindow() {
        resize?.cancel()
        super.onDetachedFromWindow()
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
    fun voiceStatus(
        status: String = "",
        listening: Boolean = false,
        decoding: Boolean = false,
        onNotice: (() -> Unit)? = null,
    ) {
        dictating = listening || decoding
        meter.setListening(listening)
        mic?.apply {
            isEnabled = !decoding
            setImageResource(if (listening) R.drawable.ic_assist_stop else R.drawable.ic_assist_mic)
            contentDescription = AppStrings.get(context, if (listening) R.string.assistant_end_voice else R.string.assistant_mic)
            imageTintList = ColorStateList.valueOf(if (listening) palette.accent else muted)
        }
        transcript.update(null, null, status, onNotice)
        syncSubmit()
    }

    fun insertDictation(text: String) {
        val cursor = input.selectionEnd.takeIf { it in 0..input.length() } ?: input.length()
        input.text.insert(cursor, text)
        input.setSelection(cursor + text.length)
        if (isShown) focusInput()
    }

    fun render(
        newQuestion: String?,
        reply: String?,
        status: String,
        busy: Boolean,
        canStop: Boolean,
        onNotice: (() -> Unit)? = null,
    ) {
        if (newQuestion != null) input.hint = AppStrings.get(context, R.string.assistant_follow_up)
        transcript.update(newQuestion, reply, status, onNotice)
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
}
