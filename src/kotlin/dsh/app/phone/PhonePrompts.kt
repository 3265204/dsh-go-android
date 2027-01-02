package dsh.app.phone

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import dsh.app.BuildConfig
import dsh.app.phone.a11y.injectGuard
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import dsh.app.MainActivity
import dsh.app.R
import dsh.app.i18n.AppStrings
import dsh.app.shortcuts.AssistantBridge

/** A background assistant may request attention, but only the user can open the app for it. */
internal inline fun routePhonePrompt(
    ticket: PromptTicket,
    backgroundAssistant: Boolean,
    notification: () -> Boolean,
    overlay: () -> Boolean,
    app: () -> Unit,
) {
    if (backgroundAssistant) {
        if (!notification() && !overlay() && ticket.live) ticket.unavailable()
    } else if (!overlay() && !notification()) app()
}

/** One asynchronous UI coordinator for native SafetyGate and structured engine requests. */
class PhonePrompts(
    private val app: Context,
    private val tasks: PhoneTasks,
    private val enabled: () -> Boolean,
    private val locked: () -> Boolean,
    private val notifications: NotificationGate,
    private val reopen: (String?, String?) -> Boolean,
    private val displaySelection: PhoneDisplaySelection,
    private val onUserIntervened: (PhoneTasks.Owner) -> Unit = {},
    private val foregroundPause: (PhoneTasks, PhoneTasks.Owner) -> (() -> Boolean)? = { _, _ -> null },
    private val promptsAllowed: () -> Boolean = { true },
    private val resolveTask: (Long, String?) -> PhoneTasks? = { id, _ -> tasks.takeIf { it.snapshot().id == id } },
) : UserGate {
    private val main = Handler(Looper.getMainLooper())
    private val arbiter = PromptArbiter(SystemClock::elapsedRealtime)
    private var activityOwner: Any? = null
    private var activity: Activity? = null
    private var display: Pair<PromptTicket, () -> Unit>? = null

    fun attachActivity(owner: Any, next: Activity?) {
        if (next == null && activityOwner !== owner) return
        if (activity !== next) display?.first?.activityDetached()
        activityOwner = if (next == null) null else owner
        activity = next
    }

    fun appResumed(): Boolean = activity?.let { !it.isFinishing && !it.isDestroyed && AppVisibility.isResumed(it) } == true

    fun present(request: EnginePhonePrompt, owner: Any, sourceCurrent: () -> Boolean = { true },
                reply: (Map<String, Any?>) -> Unit) {
        if (!promptsAllowed()) { reply(unavailable(PromptArbiter.SUPPRESSED)); return }
        if (!enabled()) { reply(unavailable("disabled")); return }
        val bound = request.taskId?.let { resolveTask(it, request.sessionId) } ?: if (request.taskId == null) tasks else null
        if (bound == null) { reply(unavailable("stale")); return }
        val promptEpoch = bound.admissionEpoch()
        if (bound.pausedByForegroundUser()) { reply(unavailable("stale")); return }
        val taskOwner = if (request.taskId == null) bound.beforeTaskOwner() else bound.activeOwner(request.taskId)
        if (taskOwner == null || locked()) { reply(unavailable("stale")); return }
        val ticket = arbiter.begin(request.requestId, owner,
            PromptContent(request.kind, request.text, sessionId = request.sessionId, host = request.host,
                foregroundPause = foregroundPause(bound, taskOwner)), 30_000,
            { sourceCurrent() && promptsAllowed() && enabled() && !locked() && bound.admissionEpoch() == promptEpoch && !bound.pausedByForegroundUser() && bound.isCurrent(taskOwner) })
        if (ticket == null) { reply(unavailable(if (promptsAllowed()) "busy" else PromptArbiter.SUPPRESSED)); return }
        ticket.onFinished {
            onMain {
                if (!promptsAllowed()) { reply(unavailable(PromptArbiter.SUPPRESSED)); return@onMain }
                val result = ticket.finalResult()
                // OPEN is a choice plus a navigation attempt, not proof of OS visibility.
                // Dispatch the exact route before replying: Dart may immediately cancel
                // its completed request in finally, and that must not erase a valid OPEN.
                if (result.outcome == PromptOutcome.OPEN) reopen(request.sessionId, request.host)
                reply(result.toMap())
            }
        }
        schedule(ticket)
    }

    fun cancel(requestId: String) = arbiter.cancel(requestId)
    fun detachOwner(owner: Any) { arbiter.cancelOwner(owner); attachActivity(owner, null) }
    fun stopAll() = arbiter.stopAll()
    fun suppressAll() = arbiter.suppressAll()
    fun check() = arbiter.check()
    fun upgraded(task: PhoneTasks, owner: PhoneTasks.Owner) = arbiter.current()?.upgraded(task, owner)

    override fun confirm(request: ConfirmRequest): Decision = confirmFor(tasks, null, request)

    private fun confirmFor(task: PhoneTasks, sessionId: String?, request: ConfirmRequest,
                           enabled: () -> Boolean = this.enabled): Decision {
        if (!promptsAllowed() || Looper.myLooper() == Looper.getMainLooper()) return Decision.UNAVAILABLE
        val promptEpoch = task.admissionEpoch()
        val taskOwner = request.owner ?: task.activeOwner() ?: return Decision.STOP
        if (!task.isCurrent(taskOwner)) return Decision.STOP
        if (task.pausedByForegroundUser()) return Decision.UNAVAILABLE
        // A plan grant must show every package it will approve. A chat ID is for routing only.
        val action = if (request.appPackages.isEmpty()) request.sentence.take(4096) else request.sentence
        val text = labelled(sessionId, taskOwner, action) + (request.cause?.let { "\n" + PhonePromptUi.reason(app, it) } ?: "")
        val ticket = arbiter.begin(null, task,
            PromptContent(PromptKind.NATIVE_CONFIRM, text, request, sessionId = sessionId,
                foregroundPause = foregroundPause(task, taskOwner)), request.timeoutMs.coerceIn(1, 120_000),
            { promptsAllowed() && enabled() && !locked() && task.admissionEpoch() == promptEpoch && !task.pausedByForegroundUser() && task.isCurrent(taskOwner) }) ?: return Decision.UNAVAILABLE
        ticket.upgraded(task, taskOwner)
        schedule(ticket)
        val result = ticket.await()
        if (!promptsAllowed() || result.reason == PromptArbiter.SUPPRESSED) return Decision.UNAVAILABLE
        // Revocation/lock is not a user STOP. Reuse the worker interruption path.
        if (result.outcome == PromptOutcome.STOPPED && result.reason != null) throw InterruptedException()
        return when (result.outcome) {
            PromptOutcome.ALLOW_ONCE -> Decision.ALLOW_ONCE
            PromptOutcome.UNRESTRICTED -> Decision.UNRESTRICTED_FOR_TASK
            PromptOutcome.ALLOW_APP -> Decision.ALLOW_APP_FOR_TASK
            PromptOutcome.ALLOW_VISUAL -> Decision.ALLOW_VISUAL_FOR_TASK
            PromptOutcome.REJECT -> { onUserIntervened(taskOwner); Decision.DENY }
            PromptOutcome.STOPPED -> { onUserIntervened(taskOwner); Decision.STOP }
            PromptOutcome.UNAVAILABLE -> Decision.UNAVAILABLE
            PromptOutcome.TIMEOUT -> Decision.TIMEOUT
            else -> Decision.DENY
        }
    }

    override fun handoff(reason: String, timeoutMs: Long): HandoffResult = handoff(reason, timeoutMs, null)

    override fun handoff(reason: String, timeoutMs: Long, cause: HandoffCause?): HandoffResult =
        handoffFor(tasks, null, reason, timeoutMs, cause, tasks.activeOwner())

    override fun handoff(reason: String, timeoutMs: Long, cause: HandoffCause?, owner: PhoneTasks.Owner): HandoffResult =
        handoff(reason, timeoutMs, cause, owner, null)

    override fun handoff(reason: String, timeoutMs: Long, cause: HandoffCause?, owner: PhoneTasks.Owner, takeover: HandoffTakeover?): HandoffResult =
        handoffFor(tasks, null, reason, timeoutMs, cause, owner, takeover = takeover)

    private fun handoffFor(task: PhoneTasks, sessionId: String?, reason: String, timeoutMs: Long, cause: HandoffCause?, owner: PhoneTasks.Owner?,
                           enabled: () -> Boolean = this.enabled, takeover: HandoffTakeover? = null): HandoffResult {
        if (!promptsAllowed() || Looper.myLooper() == Looper.getMainLooper()) return HandoffResult.UNAVAILABLE
        val promptEpoch = task.admissionEpoch()
        val taskOwner = owner ?: return HandoffResult.UNAVAILABLE
        if (!task.isCurrent(taskOwner) || task.pausedByForegroundUser()) return HandoffResult.UNAVAILABLE
        val ticket = arbiter.begin(null, task, PromptContent(PromptKind.HANDOFF, labelled(sessionId, taskOwner, reason.take(4096)), cause = cause, sessionId = sessionId,
                takeover = PhoneControl.peek()?.takeOverCandidate(takeover), foregroundPause = foregroundPause(task, taskOwner)),
            timeoutMs.coerceIn(1, 600_000), { promptsAllowed() && enabled() && !locked() && task.admissionEpoch() == promptEpoch && !task.pausedByForegroundUser() && task.isCurrent(taskOwner) }) ?: return HandoffResult.UNAVAILABLE
        schedule(ticket)
        val result = ticket.await()
        if (!promptsAllowed() || result.reason == PromptArbiter.SUPPRESSED) return HandoffResult.UNAVAILABLE
        // Revocation/lock is not a user STOP. Reuse the worker interruption path.
        if (result.outcome == PromptOutcome.STOPPED && result.reason != null) throw InterruptedException()
        return when (result.outcome) {
            PromptOutcome.CONTINUE -> { onUserIntervened(taskOwner); HandoffResult.CONTINUE }
            PromptOutcome.STOPPED -> { onUserIntervened(taskOwner); HandoffResult.STOP }
            PromptOutcome.TIMEOUT -> HandoffResult.TIMEOUT
            PromptOutcome.DISMISSED -> HandoffResult.DISMISSED
            else -> HandoffResult.UNAVAILABLE
        }
    }

    /** Native task numbers distinguish concurrent requests without disclosing a chat UUID. */
    private fun labelled(sessionId: String?, owner: PhoneTasks.Owner, text: String) =
        if (sessionId == null) text else AppStrings.get(app, R.string.phone_prompt_task, owner.taskId, text)

    /** One UI arbiter, but every native ticket retains its own task and conversation. */
    fun scoped(task: PhoneTasks, sessionId: String?, enabled: () -> Boolean = this.enabled): UserGate = object : UserGate {
        override fun confirm(request: ConfirmRequest): Decision = confirmFor(task, sessionId, request, enabled)
        override fun handoff(reason: String, timeoutMs: Long): HandoffResult =
            handoffFor(task, sessionId, reason, timeoutMs, null, task.activeOwner(), enabled)
        override fun handoff(reason: String, timeoutMs: Long, cause: HandoffCause?, owner: PhoneTasks.Owner): HandoffResult =
            handoff(reason, timeoutMs, cause, owner, null)

        override fun handoff(reason: String, timeoutMs: Long, cause: HandoffCause?, owner: PhoneTasks.Owner, takeover: HandoffTakeover?): HandoffResult =
            handoffFor(task, sessionId, reason, timeoutMs, cause, owner, enabled, takeover)
        override fun status(text: String?) = status(text, displaySelection.currentGuard(task))
        override fun status(text: String?, ifCurrent: (() -> Unit) -> Boolean) =
            publishStatus(text, displaySelection.scoped(task, ifCurrent))
        override fun close(ifCurrent: (() -> Unit) -> Unit) = closeTask(task, ifCurrent)
    }

    fun stopTask(task: PhoneTasks) = arbiter.cancelOwner(task)

    override fun status(text: String?) = status(text, displaySelection.currentGuard(tasks))

    override fun status(text: String?, ifCurrent: (() -> Unit) -> Boolean) =
        publishStatus(text, displaySelection.scoped(tasks, ifCurrent))

    private fun publishStatus(text: String?, ifCurrent: (() -> Unit) -> Boolean) {
        notifications.status(text, ifCurrent)
        PhoneRegistry.overlayGate?.status(text, ifCurrent)
    }

    override fun close(ifCurrent: (() -> Unit) -> Unit) = closeTask(tasks, ifCurrent)

    private fun closeTask(task: PhoneTasks, ifCurrent: (() -> Unit) -> Unit) {
        val captured = arbiter.current()?.takeIf { it.owner === task }
        onMain {
            var accepted = false
            ifCurrent { accepted = true }
            // A ticket, not a reusable task reference; callbacks/UI run outside the task lock.
            if (accepted) captured?.stop()
        }
    }

    private fun schedule(ticket: PromptTicket) {
        val tick = object : Runnable {
            override fun run() {
                if (!ticket.live) return
                main.postDelayed(this, minOf(250, ticket.remainingMs).coerceAtLeast(1))
            }
        }
        ticket.onFinished {
            onMain {
                main.removeCallbacks(tick)
                if (display?.first === ticket) clearDisplay()
            }
        }
        onMain {
            if (!ticket.live) return@onMain
            tick.run()
            val overlay = PhoneRegistry.overlayGate as? PhonePromptPresenter
            val backgroundAssistant = AssistantBridge.isAssistantSession(ticket.content.sessionId) && !appResumed()
            routePhonePrompt(
                ticket, backgroundAssistant,
                notification = { show(ticket, PromptSurface.NOTIFICATION, presenter = notifications::showPrompt) },
                overlay = {
                    overlay != null && show(ticket, PromptSurface.OVERLAY, !backgroundAssistant, overlay::showPrompt)
                },
                app = { showApp(ticket) },
            )
        }
    }

    private fun show(ticket: PromptTicket, surface: PromptSurface, announce: Boolean = true,
                     presenter: (PromptPresentation) -> (() -> Unit)?): Boolean {
        if (!ticket.live) return false
        clearDisplay()
        val p = ticket.attempt(surface) ?: return false
        val handle = runCatching { presenter(p) }.getOrNull()
        if (handle == null) { p.retire(); return false }
        if (!p.live) { handle(); return false }
        display = ticket to handle
        if (announce) notifications.showWaiting(p)
        return true
    }

    private fun showApp(ticket: PromptTicket, alreadyLaunching: Boolean = false) {
        if (!ticket.live) return
        val host = activity
        if (host != null && appResumed()) {
            if (!show(ticket, PromptSurface.APP) { PhonePromptUi.showDialog(host, it) }) ticket.unavailable()
            return
        }
        if (!promptsAllowed() || (!alreadyLaunching && !reopen(ticket.content.sessionId, ticket.content.host))) {
            ticket.unavailable(); return
        }
        val deadline = minOf(ticket.deadline, SystemClock.elapsedRealtime() + 3_000)
        val wait = object : Runnable {
            override fun run() {
                if (!ticket.live) return
                val next = activity
                if (next != null && appResumed()) {
                    if (!show(ticket, PromptSurface.APP) { PhonePromptUi.showDialog(next, it) }) ticket.unavailable()
                } else if (SystemClock.elapsedRealtime() >= deadline) ticket.unavailable()
                else main.postDelayed(this, 100)
            }
        }
        main.postDelayed(wait, 100)
        ticket.onFinished { main.removeCallbacks(wait) }
    }

    /** Activity PendingIntent, not a receiver/service launching an Activity on a notification tap. */
    fun handleOpenIntent(intent: Intent): Boolean {
        if (intent.action != ACTION_OPEN) return false
        val nonce = intent.getStringExtra(EXTRA_NONCE) ?: return true
        val ticket = arbiter.current() ?: return true
        val p = ticket.presentation(nonce) ?: return true
        if (!p.live || !p.shown || injectGuard.blocksNotificationChoice()) return true
        if (ticket.content.kind == PromptKind.REVIEW) p.choose(PromptChoice.OPEN)
        else {
            p.retire()
            clearDisplay()
            showApp(ticket, alreadyLaunching = true)
        }
        return true
    }

    private fun clearDisplay() {
        val old = display
        display = null
        old?.second?.let { runCatching { it() } }
    }

    private fun onMain(block: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) block() else main.post(block)
    }

    companion object {
        private const val ACTION_OPEN = "${BuildConfig.APPLICATION_ID}.phone.OPEN_PROMPT"
        private const val EXTRA_NONCE = "phone_prompt_nonce"
        fun unavailable(reason: String) = PromptResult(PromptOutcome.UNAVAILABLE, PromptSurface.NONE, reason).toMap()
        fun openIntent(app: Context, p: PromptPresentation): Intent = Intent(app, MainActivity::class.java)
            .setAction(ACTION_OPEN).setData(Uri.parse("dsh-phone-prompt://request/${p.nonce}"))
            .putExtra(EXTRA_NONCE, p.nonce)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
    }
}
