package dsh.app.phone

import org.junit.Assert.*
import org.junit.Test

class PhonePromptSuppressionTest {
    @Test fun switchRevokesVisibleButtonAndQueuedEngineReply() {
        val arbiter = PromptArbiter({ 10 }, { "nonce" })
        var allowed = true
        val content = PromptContent(PromptKind.APPROVAL, "Synthetic approval")
        val completed = checkNotNull(arbiter.begin("completed", Any(), content, 1000) { allowed })
        val shown = checkNotNull(completed.attempt(PromptSurface.OVERLAY))
        assertTrue(shown.markShown())
        assertTrue(shown.choose(PromptChoice.ALLOW_ONCE))
        assertEquals(PromptOutcome.ALLOW_ONCE, completed.finalResult().outcome)

        val active = checkNotNull(arbiter.begin("active", Any(), content, 1000) { allowed })
        val notification = checkNotNull(active.attempt(PromptSurface.NOTIFICATION))
        assertTrue(notification.markShown())
        allowed = false
        arbiter.suppressAll()
        allowed = true
        assertFalse(notification.choose(PromptChoice.ALLOW_ONCE))
        assertEquals(PromptArbiter.SUPPRESSED, active.finalResult().reason)
        assertEquals(PromptArbiter.SUPPRESSED, completed.finalResult().reason)
        assertEquals(PromptOutcome.STOPPED, completed.finalResult().outcome)
        assertNotNull(arbiter.begin("new-after-enabling", Any(), content, 1000) { allowed })
    }
}
