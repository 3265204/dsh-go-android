package dsh.app.shortcuts

import dsh.app.phone.PhoneControl
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class PhoneReturnTest {
    private val task = PhoneControl.LiveTask(42L, line = null, app = null, paused = false)

    @Test fun onlyPausesAnActiveTaskRunningOnTheUsersScreen() {
        assertTrue(shouldPauseOnReturn(42L, task) { false })
        assertFalse(shouldPauseOnReturn(42L, task) { true })
    }

    @Test fun staleOrPausedTasksNeverInspectAnotherScreensPreview() {
        assertFalse(shouldPauseOnReturn(42L, null) { error("no task") })
        assertFalse(shouldPauseOnReturn(41L, task) { error("wrong task") })
        assertFalse(shouldPauseOnReturn(42L, task.copy(paused = true)) { error("paused") })
    }
}
