package dsh.app.runtime

/** One launch attempt, retained after exit but replaced before the next attempt. No preferences. */
class LaunchDiagnostics {
    val selectedMode: String = "native"
    @Volatile var spawned = false
        private set
    @Volatile var failureReason: String? = null
        private set

    fun spawned() { spawned = true }
    fun failed(reason: String) { failureReason = reason }
    fun currentMode(alive: Boolean): String? = if (spawned && alive) selectedMode else null
}
