@file:Suppress("DEPRECATION")

package dsh.app.phone

import android.os.Bundle
import android.test.InstrumentationTestCase
import dsh.app.phone.background.BackgroundDisplay
import dsh.app.phone.background.PrivilegedChannel
import dsh.app.phone.background.Proto
import dsh.app.phone.background.Reasons

/** Real Android Bundles and driver admission, with a local peer and no installed app targets. */
class DndDisplaySwitchTest : InstrumentationTestCase() {
    private val notes = PhoneAppIdentity("example.notes", 10123)
    private val editor = PhoneAppIdentity("example.editor", 10124)

    private class Peer : PrivilegedChannel {
        override val backgroundLimit = 1
        var independent = true
        var display = 7
        var wrongApp = false
        var owner: String? = null
        val launches = mutableListOf<Pair<String, Boolean>>()
        override fun alive() = true
        override fun close() = Unit

        override fun execute(request: Bundle, beforeSend: () -> Unit): Bundle {
            beforeSend()
            val op = request.getString(Proto.OP)
            if (op == Proto.OP_PROBE) return Bundle()
            check(request.getInt(Proto.OWNER_SCOPE_VERSION) == 1)
            val key = checkNotNull(request.getString(Proto.OWNER))
            if (owner == null) owner = key
            check(owner == key)
            return Bundle().apply {
                putString(Proto.OWNER, key)
                putInt(Proto.OWNER_SCOPE_VERSION, 1)
                putBoolean(Proto.OK, true)
                when (op) {
                    Proto.OP_LAUNCH -> {
                        check(request.get(Proto.WANT_IMAGE) == false)
                        val pkg = checkNotNull(request.getString(Proto.PKG))
                        val existing = request.getBoolean(Proto.EXISTING_DISPLAY_ONLY)
                        if (launches.isEmpty()) putBoolean(Proto.SCOPE_ACCEPTED, true)
                        launches += pkg to existing
                        putInt(Proto.DISPLAY_ID, display)
                        putInt(Proto.TARGET_IDENTITY_VERSION, 1)
                        putString(Proto.PKG, if (wrongApp) "example.other" else pkg)
                        putInt(Proto.TARGET_UID, request.getInt(Proto.TARGET_UID))
                        putInt(Proto.BACKGROUND_OPEN_EVIDENCE, 1)
                        if (independent) putBoolean(Proto.INDEPENDENT_LOCK, true)
                    }
                    Proto.OP_RELEASE -> {
                        putInt(Proto.RELEASE_RECEIPT, 1)
                        putBoolean("released", true)
                        putBoolean(Proto.TASK_SCOPE_EMPTY, true)
                    }
                    else -> error("unexpected operation")
                }
            }
        }
    }

    private fun fixture(run: (Peer, BackgroundDisplay) -> Unit) {
        check(instrumentation.targetContext.packageName == "app.littlefish.android.test")
        val peer = Peer()
        val driver = BackgroundDisplay({ peer }, { true }, { it(); true })
        try { run(peer, driver) } finally { assertTrue(driver.release()) }
    }

    fun testSwitchAndReturnKeepTheOriginalDisplay() = fixture { peer, driver ->
        assertFalse(driver.open(notes, true) { true }.ok)
        assertTrue(peer.launches.isEmpty())
        assertTrue(driver.open(notes).backgroundOpenConfirmed)
        assertTrue(driver.canContinue(peer))
        assertFalse(driver.canContinue(Peer()))
        assertTrue(driver.open(editor, true) { driver.canContinue(peer) }.backgroundOpenConfirmed)
        assertTrue(driver.open(notes, true) { driver.canContinue(peer) }.backgroundOpenConfirmed)
        assertEquals(listOf(notes.packageName to false, editor.packageName to true, notes.packageName to true), peer.launches)
        driver.seal()
        assertFalse(driver.canContinue(peer))
        assertFalse(driver.open(editor, true) { true }.ok)
        assertEquals(3, peer.launches.size)
    }

    fun testFallbackCannotStartALockedSwitch() = fixture { peer, driver ->
        peer.independent = false
        assertTrue(driver.open(notes).backgroundOpenConfirmed)
        assertFalse(driver.canContinue(peer))
        assertFalse(driver.open(editor, true) { true }.ok)
        assertEquals(1, peer.launches.size)
    }

    fun testMismatchedReceiptsNeverGrantASecondAttempt() {
        for (differentDisplay in listOf(true, false)) fixture { peer, driver ->
            assertTrue(driver.open(notes).backgroundOpenConfirmed)
            if (differentDisplay) peer.display++ else peer.wrongApp = true
            val failure = runCatching { driver.open(editor, true) { true } }.exceptionOrNull()
            assertTrue(failure is IllegalStateException)
            assertEquals(Reasons.of("targetLeftDisplay"), failure?.message)
            assertFalse(driver.canContinue(peer))
            assertFalse(driver.open(editor, true) { true }.ok)
            assertEquals(2, peer.launches.size)
        }
    }
}
