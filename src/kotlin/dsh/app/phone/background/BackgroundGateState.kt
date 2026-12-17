package dsh.app.phone.background

/** The last failed connection attempt, shown on the settings page while no channel is live. */
internal class BackgroundGateState {
    data class Snapshot(val connectionError: Int? = null)

    @Volatile var snapshot = Snapshot()
        private set

    @Synchronized fun reset() { snapshot = Snapshot() }

    /** A connect that failed. Cleared by the next connection, or a reset. */
    @Synchronized fun connectionFailed(reason: Int, mayApply: () -> Boolean) {
        if (mayApply()) snapshot = Snapshot(reason)
    }

    /** A connection can replace only the failure observed before that attempt started. */
    @Synchronized fun connected(observed: Snapshot) {
        if (snapshot === observed && snapshot.connectionError != null) snapshot = Snapshot()
    }
}

/** One retry budget for the entire explicit settings action, including the final probe. */
internal fun checkSelectedChannel(shared: Boolean, mayRetry: () -> Boolean, attempt: () -> String?): String? {
    val failure = attempt() ?: return null
    val transient = if (shared) failure in setOf("binderDied", "noBinder", "protocolMismatch")
        else failure == "noResponse"
    if (!transient || Thread.currentThread().isInterrupted || !mayRetry()) return failure
    return attempt()
}

/** A failed operation is never replayed. Only an idle, opted-in channel may reconnect. */
internal fun exchangeRecoveryBlock(reason: String, kept: Boolean, taskBound: Boolean,
                                   foreground: Boolean, active: () -> Boolean): String? = when {
    !kept -> "keepDisabled"
    reason != "binderDied" && reason != "exchangeFailed" -> reason
    taskBound -> "taskBound"
    !foreground -> "notForeground"
    !active() -> "inactive"
    else -> null
}
