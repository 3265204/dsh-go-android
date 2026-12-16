package dsh.app.phone

import dsh.app.phone.runtime.*
import java.util.concurrent.atomic.AtomicBoolean

internal class HandoffWait(val owner: PhoneTasks.Owner, val takeover: HandoffTakeover?, var userTookOver: Boolean = false)

internal data class SeenFrame(val owner: PhoneTasks.Owner, val driver: PhoneDriver, val id: String,
                        val frame: RuntimeFrame?, val previous: RuntimeFrame? = null, val context: Any? = null) {
    fun belongsTo(value: PhoneTasks.Owner) = owner.taskId == value.taskId && owner.lifecycle == value.lifecycle
    fun frames() = listOfNotNull(frame, previous)
    fun contains(value: String) = id == value || previous?.snapshot?.id == value
}

internal data class Out(
    val text: String,
    val error: Boolean = false,
    val screen: ScreenSnapshot? = null,
    val app: String? = null,
    val summary: String? = null,
    val decision: String? = null,
    val planResult: PhonePlanResult? = null,
    val openedPackage: String? = null,
    /** All sources represented in the body, including capture-based target diagnostics. */
    val readSources: Set<String> = emptySet(),
    val targetSensitive: Boolean? = null,
    val inputLabel: String? = null,
    val inputPackage: String? = null,
    val acknowledgementSources: Set<String>? = null,
    val targetPackage: String? = null,
    val traceIndex: Int? = null,
    /** One collection batch and its attached screen were authorized together. */
    val readPolicy: PhonePolicies? = null,
    val sensitiveWriteAcknowledged: Boolean = false,
    /** Native TYPE accepted on this route, independent of submit or page completion. */
    val acknowledgedInputOn: PhoneScreen? = null,
    val candidates: List<PlanCandidate> = emptyList(),
    /** RUN serializes screen text through planResult; retain typed delivery metadata separately. */
    val returnedObservation: ScreenSnapshot? = null,
    val probeCollection: PhoneProbeCollection? = null,
)

internal class DeadlineBeforeDispatch : Exception()

internal class DispatchDeadline(val remainingMs: () -> Long, private val admissionDeadlineReached: () -> Boolean?) {
    val reached = AtomicBoolean(false)
    val cancelled = AtomicBoolean(false)
    fun wasCancelled() = cancelled.get() || admissionDeadlineReached() == false
    fun allowed(): Boolean {
        if (reached.get() || cancelled.get()) return false
        if (remainingMs() > 0) return true
        val cause = admissionDeadlineReached()
        if (cause == false || Thread.currentThread().isInterrupted && cause != true) cancelled.set(true)
        else reached.set(true)
        return false
    }
}

internal data class WorkerCheckpoint(val progress: RuntimeProgress, val inputReceipt: String? = null)

internal data class InputReceipt(val step: Int, val prepared: Boolean = false,
                                val textApplied: Boolean = false, val completed: Boolean = false) {
    fun message(includeApplied: Boolean = true) = listOfNotNull(
        "输入前的点击已获系统确认。".takeIf { prepared }, // l10n:keep
        when {
            completed -> "输入操作已获系统确认。" // l10n:keep
            textApplied && includeApplied -> "文字输入阶段已获系统确认。" // l10n:keep
            else -> null
        },
    ).joinToString("\n")
}
