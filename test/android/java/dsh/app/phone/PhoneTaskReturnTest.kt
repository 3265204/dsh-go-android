package dsh.app.phone

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Test

class PhoneTaskReturnTest {
    private var launches = 0
    private var notices = 0

    private fun finish(assistant: Boolean, closed: Boolean = true): Map<String, Any?> {
        lateinit var result: Map<String, Any?>
        PhoneTaskReturn(
            current = { true },
            visible = { false },
            launch = { launches++; false },
            notify = { notices++; true },
            schedule = { _, _ -> error("Neither case should need a visibility check") },
            clock = { 0L },
        ).finishForCaller(closed, busy = !closed, reopen = true, assistant = assistant) { result = it }
        return result
    }

    @Test fun assistantLeavesReturnAndNotificationsToChat() {
        val result = finish(assistant = true)
        assertEquals(true, result["assistant"])
        assertEquals(true, result["closed"])
        assertEquals(true, result["current"])
        assertEquals(false, result["opened"])
        assertEquals(false, result["launched"])
        assertEquals(false, result["notified"])
        assertEquals(0, launches)
        assertEquals(0, notices)
    }

    @Test fun busyAssistantKeepsItsCompletionPending() {
        val result = finish(assistant = true, closed = false)
        assertEquals(true, result["assistant"])
        assertEquals(false, result["closed"])
        assertEquals(true, result["busy"])
        assertEquals(false, result["notified"])
    }

    @Test fun ordinaryTasksStillNotifyWhenTheAppCannotLaunch() {
        val result = finish(assistant = false)
        assertFalse(result.containsKey("assistant"))
        assertEquals(true, result["notified"])
        assertEquals(1, launches)
        assertEquals(1, notices)
    }
}
