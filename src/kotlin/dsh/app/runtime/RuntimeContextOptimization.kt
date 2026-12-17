package dsh.app.runtime

/** Snapshot the app's opt-in for each engine launch; a running engine is never reconfigured. */
internal object RuntimeContextOptimization {
    const val PREFS = "FlutterSharedPreferences"
    const val PREF_ENABLED = "flutter.context_optimization_enabled"
    const val ENV = "DSH_GO_CONTEXT_OPTIMIZATION"

    fun applyLaunchEnvironment(
        environment: MutableMap<String, String>,
        safe: Boolean,
        readEnabled: () -> Boolean,
    ) {
        val enabled = !safe && try {
            readEnabled()
        } catch (_: Exception) {
            false
        }
        // Set off explicitly so inherited env and profile .env cannot turn the mode on.
        environment[ENV] = if (enabled) "1" else "0"
    }
}
