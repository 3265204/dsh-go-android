package dsh.app.phone.background

/** Select an existing task using only observations of the owned display. */
internal sealed interface BackgroundOpenTasks {
    data class Row(val id: Int, val display: Int, val basePackage: String?, val topPackage: String?, val uid: Int?,
                   val focused: Boolean, val visible: Boolean, val token: Any?)
    data class Found(val id: Int, val inFront: Boolean, val token: Any) : BackgroundOpenTasks
    data object Absent : BackgroundOpenTasks
    data object Unconfirmed : BackgroundOpenTasks
    data object IdentityChanged : BackgroundOpenTasks

    companion object {
        private const val POLL_MS = 120L
        const val TASK_ROWS_LIMIT = 50

        /** A single-instance launcher can reuse another display's task despite MULTIPLE_TASK.
         * A truncated task query cannot establish absence. No window contents are needed. */
        fun separateLaunchAllowed(pkg: String, display: Int, rows: List<Pair<Int, Set<String>>>?): Boolean =
            display > 0 && rows != null && rows.size < TASK_ROWS_LIMIT &&
                rows.none { (id, packages) -> id < 0 || (id != display && pkg in packages) }

        /** Task membership and ordering are sampled in separate Android calls. Give a transition
         * time to settle, without repeating a launch, adopting a new task or treating unknown as absent. */
        fun await(timeoutMs: Long, uptimeMs: () -> Long, sleep: (Long) -> Unit, expected: Found? = null,
                  requireFront: Boolean = false, sample: () -> BackgroundOpenTasks): BackgroundOpenTasks {
            val deadline = uptimeMs() + timeoutMs
            while (true) {
                val result = sample()
                val remaining = deadline - uptimeMs()
                if (remaining < 0L) return Unconfirmed // A slow platform query may finish past the local wait limit.
                when (result) {
                    is Found -> {
                        if (expected != null && (result.id != expected.id || result.token != expected.token))
                            return IdentityChanged
                        if (!requireFront || result.inFront) return result
                    }
                    IdentityChanged -> return IdentityChanged
                    Absent -> if (expected == null) return Absent
                    Unconfirmed -> Unit
                }
                if (remaining == 0L) return Unconfirmed
                sleep(minOf(POLL_MS, remaining))
            }
        }

        fun select(display: Int, pkg: String, uid: Int, targetUser: Int, users: Map<Int, Int>,
                   rows: List<Row>, independentFocus: Boolean = false): BackgroundOpenTasks {
            val remaining = users.toMutableMap()
            var selected: Found? = null
            for ((i, row) in rows.withIndex()) {
                val user = remaining.remove(row.id) ?: return Unconfirmed
                if (row.display != display) return Unconfirmed
                if (user != targetUser) continue
                if (row.basePackage == null || row.topPackage == null) return Unconfirmed
                if (row.basePackage != pkg && row.topPackage != pkg) continue
                // As for a shown app, a uid that cannot be read is not compared.
                if (row.basePackage != pkg || row.topPackage != pkg || row.uid != null && row.uid != uid)
                    return IdentityChanged
                if (row.token == null) return Unconfirmed
                if (selected == null) {
                    // Some non-focus-stealing virtual screens report every task as unfocused.
                    // Confirm task order only, never input focus, with one visible exact owner.
                    val soleVisible = independentFocus && display > 0 && row.uid == uid &&
                        rows.none { it !== row && (it.focused || it.visible) }
                    selected = Found(row.id, i == 0 && row.visible && (row.focused || soleVisible), row.token)
                }
            }
            if (remaining.isNotEmpty()) return Unconfirmed
            return selected ?: Absent
        }
    }
}
