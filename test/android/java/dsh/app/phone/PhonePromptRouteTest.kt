package dsh.app.phone

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class PhonePromptRouteTest {
    private var now = 0L
    private fun ticket(kind: PromptKind) =
        checkNotNull(PromptArbiter({ now }).begin(null, Any(), PromptContent(kind, "Request"), 1000) { true })

    @Test fun assistantUsesOnlyTheNotificationAndOpensOnlyAfterAnExplicitChoice() {
        val request = ticket(PromptKind.REVIEW)
        lateinit var notification: PromptPresentation
        routePhonePrompt(request, true, notification = {
            notification = checkNotNull(request.attempt(PromptSurface.NOTIFICATION))
            notification.markShown()
        }, overlay = { error("duplicate overlay") }, app = { error("unexpected launch") })
        assertTrue(request.live)
        assertFalse(notification.choose(PromptChoice.ALLOW_ONCE))
        assertTrue(notification.choose(PromptChoice.OPEN))
        assertEquals(PromptOutcome.OPEN, request.finalResult().outcome)
    }

    @Test fun assistantCanHandOffOnTheOverlayWhenNotificationsFail() {
        val request = ticket(PromptKind.HANDOFF)
        val order = mutableListOf<PromptSurface>()
        lateinit var overlay: PromptPresentation
        routePhonePrompt(request, true, notification = {
            order += PromptSurface.NOTIFICATION
            checkNotNull(request.attempt(PromptSurface.NOTIFICATION)).retire()
            false
        }, overlay = {
            order += PromptSurface.OVERLAY
            overlay = checkNotNull(request.attempt(PromptSurface.OVERLAY))
            overlay.markShown()
        }, app = { error("unexpected launch") })
        assertEquals(listOf(PromptSurface.NOTIFICATION, PromptSurface.OVERLAY), order)
        assertTrue(overlay.choose(PromptChoice.CONTINUE))
        assertEquals(PromptOutcome.CONTINUE, request.finalResult().outcome)
    }

    @Test fun assistantWithoutAPresenterDoesNotLaunchOrApprove() {
        val request = ticket(PromptKind.APPROVAL)
        routePhonePrompt(request, true, { false }, { false }) { error("unexpected launch") }
        assertEquals(PromptOutcome.UNAVAILABLE, request.finalResult().outcome)
    }

    @Test fun expiredAssistantRequestStaysTimedOut() {
        val request = ticket(PromptKind.NATIVE_CONFIRM)
        routePhonePrompt(request, true, { false }, { now = 1001; false }) { error("unexpected launch") }
        assertEquals(PromptOutcome.TIMEOUT, request.finalResult().outcome)
    }

    @Test fun regularAndForegroundRequestsKeepTheExistingOrderAndStopAtFirstSuccess() {
        val order = listOf(PromptSurface.OVERLAY, PromptSurface.NOTIFICATION, PromptSurface.APP)
        for (available in order) {
            val attempts = mutableListOf<PromptSurface>()
            fun attempt(surface: PromptSurface): Boolean {
                attempts += surface
                return surface == available
            }
            routePhonePrompt(ticket(PromptKind.APPROVAL), false,
                notification = { attempt(PromptSurface.NOTIFICATION) },
                overlay = { attempt(PromptSurface.OVERLAY) },
                app = { attempt(PromptSurface.APP) })
            assertEquals(order.take(order.indexOf(available) + 1), attempts)
        }
    }
}
