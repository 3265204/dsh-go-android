package dsh.app.runtime

import org.junit.Assert.assertEquals
import org.junit.Test

class RuntimeContextOptimizationTest {
    private val envKey = RuntimeContextOptimization.ENV

    @Test fun normalLaunchAppliesOnlyExplicitOptIn() {
        val env = mutableMapOf(envKey to "1", "TZ" to "UTC")
        RuntimeContextOptimization.applyLaunchEnvironment(env, safe = false) { false }
        assertEquals(mapOf(envKey to "0", "TZ" to "UTC"), env)

        RuntimeContextOptimization.applyLaunchEnvironment(env, safe = false) { true }
        assertEquals(mapOf(envKey to "1", "TZ" to "UTC"), env)
    }

    @Test fun safeLaunchIgnoresPreferenceAndInheritedOptIn() {
        val env = mutableMapOf(envKey to "1")
        RuntimeContextOptimization.applyLaunchEnvironment(env, safe = true) {
            error("Safe launches must not read the preference")
        }
        assertEquals("0", env[envKey])
    }

    @Test fun nextLaunchReadsPreferenceAgainWithoutChangingPriorLaunch() {
        var enabled = true
        fun launch() = mutableMapOf<String, String>().also { env ->
            RuntimeContextOptimization.applyLaunchEnvironment(env, safe = false) { enabled }
        }

        val running = launch()
        enabled = false
        val restarted = launch()
        assertEquals("1", running[envKey])
        assertEquals("0", restarted[envKey])

        enabled = true
        assertEquals("1", launch()[envKey])
    }

    @Test fun unreadableOrMalformedPreferenceStaysOff() {
        for (failure in listOf(IllegalStateException(), ClassCastException())) {
            val env = mutableMapOf(envKey to "1")
            RuntimeContextOptimization.applyLaunchEnvironment(env, safe = false) { throw failure }
            assertEquals("0", env[envKey])
        }
    }
}
