package dsh.app.shortcuts

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test

class AssistantDeliveriesTest {
    private val deliveries = AssistantDeliveries()
    private val payload = mapOf("text" to "question", "screenImage" to byteArrayOf(1, 2))

    @Test fun coldStartsKeepMoreThanOneWindowAndHandOffEachPayloadOnce() {
        assertTrue(deliveries.enqueue("old", payload))
        assertTrue(deliveries.enqueue("new", mapOf("text" to "next")))
        assertFalse(deliveries.enqueue("old", emptyMap()))
        assertEquals(listOf("old", "new"), deliveries.waiting())
        assertFalse(deliveries.update("new", "late", accepted = false, finished = false))
        assertSame(payload, deliveries.take("old"))
        assertNull(deliveries.take("old"))
        assertFalse(deliveries.expire("old"))
        assertEquals(listOf("new"), deliveries.waiting())
        assertEquals("next", deliveries.take("new")?.get("text"))
        assertTrue(deliveries.waiting().isEmpty())
    }

    @Test fun taskBelongsToTheSubmissionEvenIfTheWindowIsGone() {
        deliveries.enqueue("one", payload)
        deliveries.take("one")
        assertTrue(deliveries.update("one", "session", accepted = false, finished = false))
        assertFalse(deliveries.update("one", "other", accepted = true, finished = true))
        assertTrue(deliveries.owns("session"))
        deliveries.onTask("session", 10)
        deliveries.onTask("other", 11)
        assertTrue(deliveries.update("one", "session", accepted = true, finished = true))
        assertFalse(deliveries.owns("session"))
        assertTrue(deliveries.ownsTask("session", 10))
        assertFalse(deliveries.ownsTask("other", 10))
        assertFalse(deliveries.ownsTask("other", 11))
        deliveries.onTask("session", 12)
        assertFalse(deliveries.ownsTask("session", 12))
        assertFalse(deliveries.update("one", "session", accepted = true, finished = true))
        assertTrue(deliveries.enqueue("one", payload))
    }

    @Test fun startupTimeoutCannotLoseAnotherSubmissionOrRetryAfterEngineRestart() {
        deliveries.enqueue("expired", payload)
        deliveries.enqueue("sending", payload)
        deliveries.enqueue("accepted", payload)
        assertTrue(deliveries.expire("expired"))
        assertNull(deliveries.take("expired"))
        assertFalse(deliveries.expire("expired"))
        deliveries.take("accepted")
        deliveries.update("accepted", "accepted-session", accepted = true, finished = false)
        assertEquals(listOf("sending"), deliveries.reset())
        assertFalse(deliveries.owns("accepted-session"))
        assertTrue(deliveries.waiting().isEmpty())
        assertNull(deliveries.take("sending"))
    }
}
