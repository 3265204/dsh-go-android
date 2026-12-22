package dsh.app.phone

import org.junit.Assert.*
import org.junit.Test

class PhonePromptSuppressionTest {
    @Test fun onlyNativeFullCardsOfferTaskUpgrade() {
        val arbiter = PromptArbiter({ 10 }, { "token" })
        val request = ConfirmRequest("Delete?", null, null, firstInApp = false, allowRound = false, allowUpgrade = true)
        val content = PromptContent(PromptKind.NATIVE_CONFIRM, "Delete?", request)
        assertFalse(PromptChoice.UNRESTRICTED in content.notificationChoices)
        assertFalse(PromptChoice.UNRESTRICTED in PromptContent(PromptKind.APPROVAL, "Engine").choices)
        val ticket = checkNotNull(arbiter.begin(null, Any(), content, 1000) { true })
        val surface = checkNotNull(ticket.attempt(PromptSurface.OVERLAY))
        assertTrue(surface.markShown())
        assertTrue(surface.choose(PromptChoice.UNRESTRICTED))
        assertEquals(PromptOutcome.UNRESTRICTED, ticket.finalResult().outcome)
    }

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
