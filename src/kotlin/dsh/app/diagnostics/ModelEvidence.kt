package dsh.app.diagnostics

/** Only closed enums and bounded integers cross the durable-log boundary.
 * Never persist the provider body, request ID or arbitrary model/route names. */
internal object ModelEvidence {
    private val outcomes = mapOf(
        "hostRetry" to setOf("scheduled", "started"),
        "turn" to setOf("failed", "completed", "stopped"),
        "prompt" to setOf("failed", "unknown"),
        "attachment" to setOf("failed"),
        "selection" to setOf("confirmed", "failed", "unknown", "defaultNotSaved"),
        "manualRetry" to setOf("accepted", "failed", "unknown"),
    )
    private val codes = setOf(
        "AUTH", "INVALID_CREDENTIAL", "MISSING_CREDENTIAL", "QUOTA", "ACCOUNT_QUOTA",
        "SIWC_SIGN_IN_REQUIRED", "subscription_sharing_usage_limit_exceeded", "RATE_LIMIT",
        "CONTEXT_WINDOW_EXCEEDED", "SERVER", "TIMEOUT", "TRANSPORT", "EMPTY_RESPONSE",
        "CLIENT_UPGRADE_REQUIRED", "MODEL_UNSUPPORTED", "UNSUPPORTED_REASONING_EFFORT",
        "MODEL_DOES_NOT_SUPPORT_IMAGES", "session/model-unavailable", "session/provider-models-unavailable",
        "session/writer-held", "session/agent-busy", "session/attachment-invalid",
        "RESPONSE_TOO_LARGE", "CARRIER_LOST", "CARRIER_REFUSED", "PROTOCOL", "CLOSED", "HTTP",
        "INVALID_TOOL_ARGUMENTS", "STREAM_CLOSED", "MALFORMED_RESPONSE", "PI_AI_ERROR", "INVALID_RESPONSE",
        "INVALID_REQUEST", "UNKNOWN_MODEL", "NO_ADAPTER", "MODEL_SWITCH_COMPACTION_FAILED", "CONTENT_REFUSED",
        "ACCOUNT_SIGN_IN_REQUIRED", "ACCOUNT_TOKEN_INVALID", "INVALID_CONFIG", "UNSUPPORTED_CONTENT",
        "UNSUPPORTED_OPTION", "settings/default-save-failed",
    )
    private val publicModels = setOf(
        "deepseek-v4-pro", "deepseek-v4-flash", "deepseek-v4.1-flash", "deepseek-v4.1-pro",
        "deepseek-chat", "deepseek-reasoner", "deepseek-flash",
    )
    private val http = Regex("HTTP_[45][0-9]{2}")

    fun sanitize(fields: Map<*, *>, at: Long): Map<String, Any?>? {
        if (at !in 0..253402300799999L) return null
        val stage = fields["stage"] as? String ?: return null
        val outcome = fields["outcome"] as? String ?: return null
        if (stage.length > 16 || outcome.length > 16 || outcomes[stage]?.contains(outcome) != true) return null
        val result = mutableMapOf<String, Any?>("at" to at, "stage" to stage, "outcome" to outcome)
        (fields["code"] as? String)?.let { code ->
            result["code"] = if (code.length <= 48 && (code in codes || http.matches(code))) code else "UNKNOWN"
        }
        (fields["selection"] as? String)?.let { model ->
            result["selection"] = if (model.length <= 32 && model in publicModels) model else "other"
        }
        fun bounded(key: String, range: IntRange) {
            val number = when (val value = fields[key]) {
                is Int -> value.toLong()
                is Long -> value
                else -> return
            }
            if (number in range.first.toLong()..range.last.toLong()) result[key] = number.toInt()
        }
        bounded("status", 100..599)
        bounded("group", 0 until (1 shl 30))
        bounded("retry", 1..100_000)
        bounded("maxRetries", 0..100_000)
        bounded("delayMs", 0..86_400_000)
        return result
    }
}
