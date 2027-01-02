package dsh.app.runtime

import dsh.app.files.saf.RootMaintenanceActiveException
import dsh.app.files.saf.SafShareState
import dsh.app.runtime.RuntimeController.Phase
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class LegacyTransferTest {
    private val options = RuntimeServiceRecovery.Snapshot(phoneStorage = false, visualReplies = true)
    private val recovery = RuntimeServiceRecovery(initial = options) { true }

    @Test fun exportKeepsManualSharingPreferencesAndBlocksStartsUntilRelease() {
        for (maintenance in listOf(true, false)) {
            val state = SafShareState(workspace = true, rootMaintenance = maintenance)
            state.confirmRootStopped()
            state.beginLegacyTransfer(true, Phase.ERROR, stopped = true, recovery)
            try {
                assertFalse(state.rootMaintenanceReady)
                assertThrows(RootMaintenanceActiveException::class.java) { state.requireRuntimeAvailable() }
                val generation = state.generation("workspace")
                state.withReadSnapshot {
                    assertThrows(SecurityException::class.java) { state.withAccess("workspace", { true }) {} }
                }
                assertEquals(generation, state.generation("workspace"))
            } finally {
                state.endRootChange()
            }
            assertTrue(state.workspaceEnabled)
            assertEquals(maintenance, state.rootMaintenanceReady)
            assertEquals(maintenance, state.runtimeBlocked)
        }
    }

    @Test fun pendingStartAndAnUnfinishedStopRejectExportWithoutTakingTheBarrier() {
        val state = SafShareState()
        fun refused(stopped: Boolean) {
            val failure = assertThrows(ImportFailure::class.java) {
                state.beginLegacyTransfer(true, Phase.INSTALLED, stopped, recovery)
            }
            assertEquals("runtime_not_stopped", failure.reason)
            assertFalse(state.runtimeBlocked)
        }
        refused(stopped = false)
        for (temporary in listOf(true, false)) {
            recovery.request(options, hasTemporaryEnvironment = temporary)
            refused(stopped = true)
            recovery.clear()
            state.beginLegacyTransfer(true, Phase.INSTALLED, stopped = true, recovery)
            state.endRootChange()
        }
    }

    @Test fun importsNeedAnUnsharedStoppedDestinationBeforeInstallation() {
        val fresh = SafShareState()
        fun refused(state: SafShareState, phase: Phase = Phase.NOT_INSTALLED, stopped: Boolean = true) {
            val failure = assertThrows(ImportFailure::class.java) {
                state.beginLegacyTransfer(false, phase, stopped, recovery)
            }
            assertEquals("occupied", failure.reason)
        }
        refused(SafShareState(workspace = true))
        refused(SafShareState(rootMaintenance = true))
        refused(fresh, phase = Phase.INSTALLED)
        refused(fresh, stopped = false)
        fresh.beginLegacyTransfer(false, Phase.NOT_INSTALLED, stopped = true, recovery)
        assertTrue(fresh.runtimeBlocked)
        fresh.endRootChange()
        assertFalse(fresh.runtimeBlocked)
    }
}
