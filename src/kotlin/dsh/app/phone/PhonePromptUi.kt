package dsh.app.phone

import android.app.Activity
import android.app.Dialog
import android.content.Context
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityManager
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.TextView
import dsh.app.R
import dsh.app.i18n.AppStrings
import dsh.app.phone.a11y.injectGuard
import dsh.app.theme.NativePopupChrome

/** Fixed application chrome; request text is never parsed as markup, links or actions. */
internal object PhonePromptUi {
    fun heading(ctx: Context, kind: PromptKind): String = AppStrings.get(ctx, when (kind) {
        PromptKind.APPROVAL -> R.string.phone_prompt_approval_title
        PromptKind.REVIEW -> R.string.phone_prompt_review_title
        PromptKind.NATIVE_CONFIRM -> R.string.phone_prompt_native_title
        PromptKind.HANDOFF -> R.string.phone_prompt_handoff_title
    })

    /** The card names the underlying rule, not a model-supplied title. */
    fun heading(ctx: Context, content: PromptContent): String =
        content.cause?.let { handoffCause(ctx, it) } ?: heading(ctx, content.kind)

    private fun title(ctx: Context, content: PromptContent): String =
        AppStrings.appName(ctx) + AppStrings.get(ctx, R.string.phone_title_separator) + heading(ctx, content)

    fun handoffCause(ctx: Context, cause: HandoffCause): String = AppStrings.get(ctx, when (cause) {
        HandoffCause.SECRET -> R.string.overlay_handoff_secret
        HandoffCause.SYSTEM -> R.string.overlay_handoff_system
        HandoffCause.DENY_LIST -> R.string.overlay_handoff_deny_list
    })

    fun reason(ctx: Context, cause: ConfirmCause): String = AppStrings.get(ctx, when (cause) {
        ConfirmCause.VERIFY_TARGET -> R.string.phone_prompt_verify_target
        ConfirmCause.EVERY_WRITE -> R.string.phone_prompt_each_action
        ConfirmCause.SENSITIVE -> R.string.phone_prompt_sensitive
        ConfirmCause.SUBMIT -> R.string.phone_prompt_submit
        ConfirmCause.COORDINATE -> R.string.phone_prompt_coordinate
        ConfirmCause.RETRY -> R.string.phone_prompt_retry
    })

    fun label(ctx: Context, choice: PromptChoice): String = AppStrings.get(ctx, when (choice) {
        PromptChoice.ALLOW_ONCE -> R.string.phone_prompt_allow_once
        PromptChoice.UNRESTRICTED -> R.string.phone_prompt_unrestricted
        PromptChoice.ALLOW_APP -> R.string.phone_prompt_allow_app
        PromptChoice.ALLOW_VISUAL -> R.string.phone_prompt_allow_visual
        PromptChoice.REJECT -> R.string.phone_prompt_reject
        PromptChoice.OPEN -> R.string.phone_prompt_open
        PromptChoice.LATER -> R.string.phone_prompt_later
        PromptChoice.STOP -> R.string.phone_prompt_stop
        PromptChoice.CONTINUE -> R.string.phone_prompt_continue
    })

    fun card(ctx: Context, p: PromptPresentation, availableHeight: (() -> Int)? = null): View {
        val chrome = NativePopupChrome(ctx)
        val main = Handler(Looper.getMainLooper())
        val prompt = p.ticket.content
        val remaining = chrome.hint()
        val tick = object : Runnable {
            private var lastSecond = -1
            override fun run() {
                if (!p.live) return
                val seconds = ((p.ticket.remainingMs + 999) / 1000).toInt()
                if (seconds != lastSecond) {
                    lastSecond = seconds
                    remaining.text = AppStrings.get(ctx, R.string.phone_prompt_remaining, seconds)
                }
                main.postDelayed(this, 500)
            }
        }
        tick.run()
        p.ticket.onFinished { main.removeCallbacks(tick) }
        val armedAt = SystemClock.elapsedRealtime() + 600
        val choices = prompt.choices
        val primary = primaryChoice(choices)
        val build: android.widget.LinearLayout.() -> Unit = {
            addView(chrome.heading(title(ctx, prompt)))
            prompt.foregroundPause?.let { pause ->
                addView(PromptButton(ctx, armedAt = 0L) { p.live && p.shown }.apply {
                    text = AppStrings.get(ctx, R.string.phone_prompt_pause)
                    contentDescription = AppStrings.get(ctx, R.string.overlay_pause_description)
                    chrome.action(this, primary = false)
                    setOnClickListener {
                        if (!pause()) announceForAccessibility(AppStrings.get(ctx, R.string.overlay_control_rejected))
                    }
                }, chrome.actionLayout(gap = 0, bottom = 8))
            }
            addView(chrome.body(prompt.text))
            addView(remaining)
            prompt.takeover?.let { takeover ->
                addView(takeOverButton(ctx, p, takeover, armedAt, main) { chrome.action(it, primary = false) }, chrome.actionLayout())
            }
            for (choice in choices) {
                addView(PromptButton(ctx, armedAt) { p.live }.apply {
                    text = label(ctx, choice)
                    chrome.action(this, primary = choice == primary)
                    setOnClickListener { p.choose(choice) }
                }, chrome.actionLayout())
            }
        }
        return if (availableHeight == null) chrome.card(content = build) else chrome.card(availableHeight, build)
    }

    /** Emphasise the smallest grant when both one step and a broader grant are offered. */
    internal fun primaryChoice(choices: List<PromptChoice>): PromptChoice? =
        listOf(PromptChoice.ALLOW_ONCE, PromptChoice.OPEN, PromptChoice.CONTINUE,
            PromptChoice.ALLOW_APP, PromptChoice.ALLOW_VISUAL).firstOrNull { it in choices }

    fun showDialog(activity: Activity, p: PromptPresentation): (() -> Unit)? {
        if (!p.live || activity.isFinishing || activity.isDestroyed || !AppVisibility.isResumed(activity)) return null
        val dialog = Dialog(activity)
        return try {
            val chrome = NativePopupChrome(activity)
            chrome.prepareWindow(dialog)
            dialog.setContentView(card(activity, p))
            dialog.setCanceledOnTouchOutside(false)
            dialog.setOnCancelListener { p.dismiss() }
            dialog.window?.apply {
                addFlags(WindowManager.LayoutParams.FLAG_SECURE)
            }
            dialog.show()
            chrome.fitWindow(dialog)
            if (!p.markShown()) { dialog.dismiss(); null } else ({ runCatching { dialog.dismiss() } })
        } catch (_: Exception) {
            runCatching { dialog.dismiss() }
            null
        }
    }

    /**
     * 在主屏接手: moves the app kept on the background screen to the main screen. The card stays,
     * so Continue still ends the handoff; the button reports the move and then steps aside.
     */
    private fun takeOverButton(ctx: Context, p: PromptPresentation, takeover: HandoffTakeover, armedAt: Long, main: Handler,
                               style: (TextView) -> TextView): View {
        val idle = AppStrings.get(ctx, R.string.overlay_take_over)
        lateinit var button: PromptButton
        fun ready() { button.text = idle; button.isEnabled = true; button.alpha = 1f }
        fun answered(reply: Map<String, Any?>?) {
            if (!p.live) return
            when (reply?.get("state")) {
                "moved" -> {
                    val pkg = (reply?.get("packageName") as? String)?.takeIf { reply?.get("foregroundConfirmed") == true }
                    button.text = if (pkg == null) AppStrings.get(ctx, R.string.overlay_took_over_unconfirmed)
                        else AppStrings.get(ctx, R.string.overlay_took_over, PhoneControl.peek()?.label(pkg) ?: pkg)
                    button.isEnabled = false; button.alpha = 0.7f
                }
                // An earlier request is still moving it; let that one finish before offering again.
                "pending" -> main.postDelayed({ if (p.live) ready() }, 3_000)
                else -> { ready(); button.text = AppStrings.get(ctx, R.string.overlay_take_over_failed) }
            }
        }
        button = PromptButton(ctx, armedAt) { p.live }.apply {
            text = idle
            style(this)
            setOnClickListener {
                val control = PhoneControl.peek()
                if (!isEnabled || control == null) return@setOnClickListener
                isEnabled = false; alpha = 0.55f
                text = AppStrings.get(ctx, R.string.overlay_taking_over)
                // The move waits for the task's own lane; keep it off the main thread.
                Thread({
                    try { control.takeOverBackgroundTask(takeover.owner.taskId, takeover) { reply -> main.post { answered(reply) } } }
                    catch (_: Exception) { main.post { answered(null) } }
                }, "dsh-take-over").apply { isDaemon = true }.start()
            }
        }
        return button
    }

    /** Same injected/obscured-input boundary as ControlOverlay, also used by the Activity fallback. */
    internal class PromptButton(ctx: Context, private val armedAt: Long, private val live: () -> Boolean) : TextView(ctx) {
        private val a11y = ctx.getSystemService(AccessibilityManager::class.java)
        private var rejected = false
        init { filterTouchesWhenObscured = true; isClickable = true; isFocusable = true; gravity = Gravity.CENTER }

        override fun dispatchTouchEvent(event: MotionEvent): Boolean {
            if (event.actionMasked == MotionEvent.ACTION_DOWN) {
                rejected = !PromptInputPolicy.allows(SystemClock.elapsedRealtime(), armedAt, live(), injectGuard.active(),
                    event.flags and (MotionEvent.FLAG_WINDOW_IS_OBSCURED or MotionEvent.FLAG_WINDOW_IS_PARTIALLY_OBSCURED) != 0)
            }
            if (rejected) {
                if (event.actionMasked == MotionEvent.ACTION_UP || event.actionMasked == MotionEvent.ACTION_CANCEL) isPressed = false
                return true
            }
            return super.dispatchTouchEvent(event)
        }

        override fun performClick(): Boolean {
            if (!PromptInputPolicy.allows(SystemClock.elapsedRealtime(), armedAt, live(), injectGuard.active(), false)) return false
            return super.performClick()
        }

        override fun onInitializeAccessibilityNodeInfo(info: AccessibilityNodeInfo) {
            super.onInitializeAccessibilityNodeInfo(info)
            info.className = "android.widget.Button"
        }

        override fun performAccessibilityAction(action: Int, arguments: Bundle?): Boolean {
            if ((action == AccessibilityNodeInfo.ACTION_CLICK || action == AccessibilityNodeInfo.ACTION_LONG_CLICK) &&
                (!live() || SystemClock.elapsedRealtime() < armedAt || injectGuard.active() || !a11y.isTouchExplorationEnabled)) return false
            return super.performAccessibilityAction(action, arguments)
        }
    }
}
