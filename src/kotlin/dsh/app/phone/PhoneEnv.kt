package dsh.app.phone

import dsh.app.phone.runtime.*
import java.time.ZoneId

enum class A11yState { CONNECTED, ENABLED_NOT_CONNECTED, DISABLED }

/** What the core needs from the device; [PhoneControl] on Android, a fake in the JVM tests. */
interface PhoneEnv {
    val installedPackage: String get() = SafetyRules.OWN_PACKAGE
    /** The master switch. */
    fun enabled(): Boolean
    fun policies(): PhonePolicies
    fun isLocked(): Boolean
    /** Only an already running, unsealed task display. Never connect or create on this check. */
    fun canContinueBackground(owner: PhoneTasks.Owner): Boolean = false
    fun gate(): UserGate?
    /** On the screen worker, wait for the calling session's assistant window to leave the display. */
    fun beforeMainScreen(): Boolean = true
    fun driver(screen: PhoneScreen): PhoneDriver?
    fun driver(screen: PhoneScreen, owner: PhoneTasks.Owner): PhoneDriver? = driver(screen)
    /** Original managed task resource only; must not connect, create or open. */
    fun existingReplayDriver(owner: PhoneTasks.Owner, app: PhoneAppIdentity): PhoneDriver? = null
    fun a11yState(): A11yState
    /** Why the background display can't be used, as a sentence for the model. */
    fun backgroundUnavailable(): String
    /** Whether the user has enabled a working 不打扰模式 right now. */
    fun backgroundReady(): Boolean = false
    /** Exact resource, including a sealed display waiting for a release receipt. Never reconnect here. */
    fun ownsBackground(owner: PhoneTasks.Owner): Boolean = false
    fun system(): SystemApi
    fun androidShell(): PhoneShellExecutor? = null
    fun uiText(): PhoneUiText = PhoneUiText.DEFAULT
    fun zone(): ZoneId
    /** Tells the person what to fix (accessibility off, …); at most once per task and kind. */
    fun notifyFix(kind: String)
    /** New native task only, under its current-owner check; no rendering or IO. */
    fun onTaskStarted(owner: PhoneTasks.Owner) {}
    /** Explain the current screen to the user; a handoff prompt alone never authorizes a move. */
    fun beforeHandoff(screen: PhoneScreen, owner: PhoneTasks.Owner): String? = null
    fun sleep(ms: Long) = Thread.sleep(ms)
    fun nowMs(): Long = SerialWorker.now()
    /** Pure native skill lookup/substitution; returned plans use the ordinary runtime. */
    fun resolvePlanSkill(name: String, params: Map<String, Any?>, owner: PhoneTasks.Owner): Either<String, PhonePlan> =
        Either.Left("当前技能没有可执行脚本，或技能计划接口尚未提供。") // l10n:keep
    /** Same lookup, with a call-local memory callback even if preparation finishes after interruption. */
    fun resolvePlanSkill(name: String, params: Map<String, Any?>, owner: PhoneTasks.Owner,
                         onPrepared: (PhonePlan) -> Unit): Either<String, PhonePlan> =
        resolvePlanSkill(name, params, owner).also { if (it is Either.Right) onPrepared(it.value) }
    /** Current run memory only; observing a repair candidate never changes action admission. */
    fun skillRepairTarget(owner: PhoneTasks.Owner): PlanAction.Tap? = null
    /** Synchronous projection only: the original plan is transient and must not be retained. */
    fun recordPlanRun(owner: PhoneTasks.Owner, plan: PhonePlan, result: PhonePlanResult,
                      traceStart: Int?, traceEnd: Int?) {}
}
