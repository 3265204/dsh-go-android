package dsh.app.diagnostics

/** Closed vocabulary only; neither Binder data nor the local phone action log enters an export. */
internal object ConnectionEvidence {
    private val modes = setOf("shizuku", "sui", "adb", "root", "off")
    private val phases = setOf("connect", "disconnect", "recover", "display")
    private val outcomes = setOf("ok", "failed", "skipped", "closed")
    private val reasons = setOf(
        "connected", "serviceUnavailable", "providerChanged", "permissionDenied", "permissionRequired",
        "bindTimeout", "unbindTimeout", "bindingBusy", "unbindFailed", "unbindDispatchFailed", "bindFailed",
        "bindDispatchFailed", "mainThread", "noBinder", "binderDied", "serverChanged", "serviceDisconnected",
        "probeFailed", "probeRejected", "serviceRejected", "muxFailed", "noResponse", "protocolMismatch",
        "cancelled", "interrupted", "unavailable", "exchangeFailed", "identityChanged",
        "transactionTooLarge", "modeChanged", "disabled", "screenOff", "keepDisabled", "notForeground",
        "inactive", "locked", "taskBound", "restoreBusy", "connectFailed", "notPaired", "networkUnavailable",
        "rootTimeout", "rootCancelled", "rootIdentityMismatch", "rootStartFailed", "rootDisconnected",
        "displayCreated", "displayUnsupported", "releasePending", "releaseUnconfirmed", "scopeBusy",
        "scopeCapacity", "scopeModeMismatch", "notLaunchable", "deadlineReached", "displayOpenFailed",
        "deviceUnavailable", "treeUnavailable", "targetUnavailable", "checkFailed", "selfCheckCleanup",
    )

    fun sanitize(fields: Map<*, *>, at: Long): Map<String, Any?>? {
        if (at !in 0L..253402300799999L) return null
        val mode = fields["mode"] as? String ?: return null
        val phase = fields["phase"] as? String ?: return null
        val reason = fields["reason"] as? String ?: return null
        val outcome = fields["outcome"] as? String ?: return null
        if (mode !in modes || phase !in phases || outcome !in outcomes || reason !in reasons) return null
        return mapOf("at" to at, "mode" to mode, "phase" to phase, "reason" to reason, "outcome" to outcome)
    }

    fun reason(code: String?, fallback: String = "unavailable"): String =
        code?.takeIf { it.length <= 32 && it in reasons } ?: fallback
}
