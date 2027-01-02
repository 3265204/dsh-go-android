package dsh.app.phone

import dsh.app.phone.SafetyGate.Verdict
import org.junit.Assert.*
import org.junit.Test

/** Screenshot coordinates inherit only the current task's actual application permission. */
class ScreenshotConsentTest {
    private val app = "example.notes"
    private val tasks = PhoneTasks().apply { begin(null) }
    private val owner = checkNotNull(tasks.activeOwner())
    private var policy = PhonePolicies()
    private val gate = SafetyGate({ policy }, tasks, { null })
    private val target = TargetInfo("b1", 0, "point", "", app, null, false, false, false)
    private val visual = VisualTarget(null, target, unreadable = true)
    private val point = PhoneAction.TapXY("b1", 10, 20)

    @Test fun screenshotInstructionsDelegateConfirmationToTheCurrentPolicy() {
        for (name in listOf(PhoneToolCatalog.SCREEN, PhoneToolCatalog.TAP_XY)) {
            val description = PhoneToolCatalog.tools.single { it.name == name }.description
            assertTrue(description.contains("直接调用"))
            assertTrue(description.contains("授权"))
            assertFalse(description.contains("仍需确认"))
        }
    }

    @Test fun priorAppPermissionCoversOnceOnlyScreenshotGesturesOnBothDisplays() {
        for (mode in ConfirmMode.entries) {
            policy = PhonePolicies(confirmMode = mode)
            if (mode == ConfirmMode.ASK) tasks.approve(app)
            for (id in listOf("s1", "b1")) for (gesture in PhoneAction.CoordinateGesture.entries) {
                val action = point.copy(screenId = id, gesture = gesture, x2 = 50, y2 = 80)
                val image = visual.copy(target = target.copy(screenId = id))
                assertSame(Verdict.Allow, gate.checkVisual(action, image, owner))
                assertSame(Verdict.Allow, gate.checkVisual(action, image.copy(unreadable = false), owner))
            }
        }
    }

    @Test fun byAppAllowsAnAttributedImageWithoutANativeTreeOrPriorAppApproval() {
        policy = PhonePolicies(confirmMode = ConfirmMode.BY_APP)
        assertFalse(tasks.isApproved(app))
        assertSame(Verdict.Allow, gate.checkVisual(point, visual, owner))
        assertTrue(gate.checkVisual(point, visual.copy(target = target.copy(label = "发送")), owner) is Verdict.Confirm)
        assertFalse(tasks.isApproved(app))
    }

    @Test fun existingRoutinePermissionDoesNotTriggerASecondVisualPrompt() {
        policy = PhonePolicies(alwaysAllowEnabled = true, alwaysAllowPackages = listOf(app))
        val scope = VisualScope.Background("resource", PhoneAppIdentity(app, 10123), Any())
        val bound = VisualTarget(scope, target.copy(label = "列表"))
        assertSame(Verdict.Allow, gate.checkVisual(point, bound, owner))
        assertFalse(tasks.hasVisualGrant(owner, scope))
        policy = PhonePolicies()
        assertTrue(gate.checkVisual(point, bound, owner) is Verdict.Confirm)
    }

    @Test fun appPermissionNeverCarriesOverToStaleUnknownSensitiveOrProtectedTargets() {
        assertTrue(gate.checkVisual(point, visual, owner) is Verdict.Confirm)
        tasks.approve(app)
        for (other in listOf(target.copy(packageName = "example.reader"), target.copy(packageName = null),
                target.copy(screenId = "b2"), target.copy(label = "删除"))) {
            assertNotSame(Verdict.Allow, gate.checkVisual(point, visual.copy(target = other), owner))
        }
        for (blocked in listOf(target.copy(packageName = "com.android.settings"), target.copy(isPassword = true),
                target.copy(isSecretField = true), target.copy(packageName = SafetyRules.OWN_PACKAGE))) {
            assertTrue(gate.checkVisual(point, visual.copy(target = blocked), owner) is Verdict.Refuse)
        }
        policy = PhonePolicies(confirmEveryWritePackages = listOf(app))
        assertTrue(gate.checkVisual(point, visual, owner) is Verdict.Confirm)
        policy = PhonePolicies(denyPackages = listOf(app))
        assertTrue(gate.checkVisual(point, visual, owner) is Verdict.Refuse)
    }

    @Test fun aGrantCannotMaskAKnownSensitiveStartingPointOrFollowAnotherApp() {
        tasks.approve(app)
        val window = VisualScope.Background("resource", PhoneAppIdentity(app, 10123), Any())
        val ordinary = VisualTarget(window, target.copy(label = "列表"))
        val sensitive = VisualTarget(window, target.copy(label = "删除"))
        for (gesture in PhoneAction.CoordinateGesture.entries) {
            val action = point.copy(gesture = gesture, x2 = 11, y2 = 50)
            assertSame(Verdict.Allow, gate.checkVisual(action, ordinary, owner))
            assertTrue(gate.checkVisual(action, sensitive, owner) is Verdict.Confirm)
            val nextApp = VisualTarget(null, target.copy(packageName = "example.editor"))
            assertTrue(gate.checkVisual(action, nextApp, owner) is Verdict.Confirm)
        }
    }

    @Test fun screenshotAndOcrMustAgreeOnTheFrameEvenUnderFullPermission() {
        policy = PhonePolicies(confirmMode = ConfirmMode.UNRESTRICTED)
        for (id in listOf("s1", "b2")) {
            assertTrue(gate.checkVisual(point, visual.copy(target = target.copy(screenId = id)), owner) is Verdict.Refuse)
            assertTrue(gate.checkWrite(WriteKind.TAP_XY, target.copy(screenId = id), app, null,
                coordinate = point, screen = PhoneScreen.BACKGROUND, visual = visual) is Verdict.Refuse)
        }
    }

    @Test fun ocrTextCannotOverrideTheRealCoordinateTarget() {
        tasks.approve(app)
        fun check(actual: TargetInfo): Verdict = gate.checkWrite(WriteKind.TAP_XY, target.copy(label = "更多"),
            app, null, coordinate = point, screen = PhoneScreen.BACKGROUND, visual = VisualTarget(null, actual))
        assertSame(Verdict.Allow, check(target))
        assertNotSame(Verdict.Allow, check(target.copy(label = "发送")))
        assertNotSame(Verdict.Allow, check(target.copy(packageName = "example.reader")))
        assertTrue(check(target.copy(isSecretField = true)) is Verdict.Refuse)
        assertTrue(check(target.copy(packageName = "com.android.settings")) is Verdict.Refuse)
    }
}
