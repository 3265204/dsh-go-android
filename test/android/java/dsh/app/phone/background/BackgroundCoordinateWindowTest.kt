package dsh.app.phone.background

import dsh.app.phone.PhoneAppIdentity
import dsh.app.phone.a11y.ImageGeometry
import dsh.app.phone.a11y.ImageObservation
import dsh.app.phone.a11y.VisualFrame
import org.junit.Assert.*
import org.junit.Test

class BackgroundCoordinateWindowTest {
    private val token = Any()
    private val scope = BackgroundCoordinateObservation.Scope(Any(), "owner", PhoneAppIdentity("example.page", 10123), true)
    private val box = BackgroundVisualObservation.Window(7, 0, 0, 720, 1600)
    private val geometry = ImageGeometry(0, 0, 1f, 1f, 720, 1600)
    private val image = ImageObservation(geometry, 100L, VisualFrame.capture(1, 1) { _, _ -> }, readableTree = true)
    private val action = BackgroundCoordinateRequest("nonce", "tap", 20, 30)
    private fun proof(id: Int, key: Any = token, task: Int = 3, activity: String = "Article") =
        BackgroundCoordinateContext(emptyList(), emptyList(), BackgroundCoordinateContext.Window(id, key, task, activity))
    private fun read(evidence: BackgroundCoordinateContext? = proof(7), origin: BackgroundCoordinateObservation.Scope = scope) =
        checkNotNull(BackgroundCoordinateObservation.create("nonce", origin, box, "tree", image, true, false, 105L, evidence))

    @Test fun newAccessibilityIdCanReferToTheExactSameWindow() {
        val observation = read()
        for (gesture in listOf("tap", "long", "swipe")) {
            val request = action.copy(gesture = gesture, x2 = 100, y2 = 200)
            assertTrue(observation.matches(scope, box.copy(id = 8), "tree", geometry, 110L, request, proof(8)))
        }
    }

    @Test fun equalContentAndBoundsNeverSubstituteForAWindowOrTaskIdentity() {
        val observation = read()
        val other = box.copy(id = 8)
        for (replacement in listOf(null, proof(8, Any()), proof(9), proof(8, task = 4), proof(8, activity = "Other"))) {
            assertFalse(observation.matches(scope, other, "tree", geometry, 110L, action, replacement))
        }
        assertFalse(observation.matches(scope, box, "tree", geometry, 110L, action, proof(7, Any())))
        assertFalse(observation.matches(scope, box, "tree", geometry, 110L, action, null))
        assertFalse(read(null).matches(scope, other, "tree", geometry, 110L, action, proof(8)))
        assertFalse(read(null).matches(scope, other, "tree", geometry, 110L, action, null))
        assertTrue(read(null).matches(scope, box, "tree", geometry, 110L, action, null))
    }

    @Test fun renumberingRequiresExactTreeFreshImageBoundsAndVerifiedTaskUid() {
        val observation = read()
        val other = box.copy(id = 8)
        val changed = proof(8)
        assertTrue(observation.matches(scope, other, "tree", geometry, image.capturedUptimeMs + image.ttlMs,
            action, changed))
        assertFalse(observation.matches(scope, other, "changed", geometry, 110L, action, changed))
        assertFalse(observation.matches(scope, other, "tree", geometry, image.capturedUptimeMs + image.ttlMs + 1,
            action, changed))
        assertFalse(observation.matches(scope, other.copy(top = 1), "tree", geometry, 110L, action, changed))
        for (current in listOf(scope.copy(uidFromTask = false), scope.copy(display = Any()), scope.copy(owner = "other"),
                scope.copy(target = PhoneAppIdentity("example.page", 10124)))) {
            assertFalse(observation.matches(current, other, "tree", geometry, 110L, action, changed))
        }
        val unverified = scope.copy(uidFromTask = false)
        assertFalse(read(origin = unverified).matches(unverified, other, "tree", geometry, 110L, action, changed))
    }
}
