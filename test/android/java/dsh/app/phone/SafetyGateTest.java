package dsh.app.phone;

import java.util.List;
import java.util.Map;
import java.util.Set;
import org.junit.Test;
import static org.junit.Assert.*;

public final class SafetyGateTest {
    private static final String APP = "example.notes", BANK = "example.bank", CHAT = "example.chat";
    private final PhoneTasks tasks = new PhoneTasks();
    private PhonePolicies policy = new PhonePolicies(List.of(BANK), List.of(CHAT),
            ConfirmMode.ALWAYS, new PhoneUnlocks(), true, List.of(BANK, CHAT, APP), false);
    private final SafetyGate gate = new SafetyGate(() -> policy, tasks, () -> null, "dsh.go.android",
            PhoneUiText.Companion.getDEFAULT(), "dsh.go.android");

    private static TargetInfo target(String pkg, String label) {
        return new TargetInfo("screen", 1, "button", label, pkg, null, false, false,
                false, null, null, null, false, null, null, null, Set.of());
    }

    private SafetyGate.Verdict tap(String pkg, String label) {
        return gate.checkWrite(WriteKind.TAP, target(pkg, label), pkg, null, null,
                false, null, null, PhoneScreen.MAIN, null, false, null);
    }

    private static void requireOnce(SafetyGate.Verdict verdict, String reason) {
        assertTrue(verdict instanceof SafetyGate.Verdict.Confirm);
        SafetyGate.Verdict.Confirm prompt = (SafetyGate.Verdict.Confirm) verdict;
        assertEquals(reason, prompt.getReason());
        assertFalse(prompt.getRequest().getAllowRound());
    }

    @Test public void automaticAllowsOrdinaryActionsOnly() {
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, tap(APP, "Next"));
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, tap("example.reader", "Next"));
        assertNotNull(gate.checkRead(BANK, null));
        assertNotNull(gate.checkOpen(BANK, null));
        assertTrue(tap(BANK, "Next") instanceof SafetyGate.Verdict.Refuse);
        assertTrue(tap("com.android.settings", "Next") instanceof SafetyGate.Verdict.Refuse);
        requireOnce(tap(CHAT, "Next"), "every-write");
        requireOnce(tap(APP, "发送"), "sensitive:发送");
        requireOnce(gate.checkWrite(WriteKind.TYPE, target(APP, "Text"), APP, null, "test",
                true, null, null, PhoneScreen.MAIN, null, false, null), "submit");
        requireOnce(gate.checkWrite(WriteKind.TAP, target(APP, "Next"), APP, null, null,
                false, null, null, PhoneScreen.MAIN, null, false, (pkg, word) -> true), "retry");
    }

    @Test public void unknownTargetsAndPerStepRulesCannotReuseApproval() {
        tasks.begin(null);
        tasks.approve(APP);
        requireOnce(tap(null, "Next"), "verify-target");
        requireOnce(tap("invalid", "Next"), "verify-target");
        requireOnce(tap(APP, ""), "verify-target");
        requireOnce(gate.checkWrite(WriteKind.TAP_XY, null, APP, null, null,
                false, null, null, PhoneScreen.MAIN, null, false, null), "tap_xy");
        requireOnce(gate.confirmation("Open?", null, null, "unknown-app", false), "unknown-app");
        requireOnce(gate.confirmation("Insert?", CHAT, null, "focus_text", true), "focus_text");
        assertTrue(gate.confirmation("Move?", BANK, null, "move-to-background", false)
                instanceof SafetyGate.Verdict.Refuse);
    }

    @Test public void onlyProvenMainWindowTapsInheritTheExplicitOptIn() {
        tasks.begin(null);
        PhoneTasks.Owner owner = tasks.activeOwner(null);
        var scope = new VisualScope.Main(new Object(), new Object(), 7, APP);
        var click = new PhoneAction.TapXY("screen", 5, 6, PhoneAction.CoordinateGesture.TAP, null, null, 400L, null);
        var proved = new VisualTarget(scope, target(APP, "Next"), false);
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, gate.checkVisual(click, proved, owner));
        requireOnce(gate.checkVisual(click, new VisualTarget(null, target(APP, "Next"), false), owner), "tap_xy");
        requireOnce(gate.checkVisual(click, new VisualTarget(scope, target(APP, "发送"), false), owner), "tap_xy");
        requireOnce(gate.checkVisual(click, new VisualTarget(scope, target(APP, "Next"), true), owner), "tap_xy");
        var stale = new PhoneAction.TapXY("other-screen", 5, 6, PhoneAction.CoordinateGesture.TAP, null, null, 400L, null);
        requireOnce(gate.checkVisual(stale, proved, owner), "tap_xy");
        var hold = new PhoneAction.TapXY("screen", 5, 6, PhoneAction.CoordinateGesture.LONG, null, null, 400L, null);
        requireOnce(gate.checkVisual(hold, proved, owner), "tap_xy");
        var denied = new VisualTarget(new VisualScope.Main(new Object(), new Object(), 8, BANK), target(BANK, "Next"), false);
        assertTrue(gate.checkVisual(click, denied, owner) instanceof SafetyGate.Verdict.Refuse);
    }

    @Test public void migrationAndModeChangesKeepListsAndTaskScope() {
        PhonePolicies saved = PhonePolicies.Companion.fromMap(policy.toMap(), new PhonePolicies());
        assertEquals(policy, saved);
        policy = PhonePolicies.Companion.fromMap(Map.of("confirmMode", "ask"), saved);
        assertEquals(saved.getDenyPackages(), policy.getDenyPackages());
        assertEquals(saved.getConfirmEveryWritePackages(), policy.getConfirmEveryWritePackages());
        assertEquals(saved.getAlwaysAllowPackages(), policy.getAlwaysAllowPackages());
        assertTrue(policy.getAlwaysAllowEnabled());
        assertFalse(policy.getAutoDismissEnabled());
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, tap(APP, "Next"));
        assertTrue(tap(APP, "发送") instanceof SafetyGate.Verdict.Confirm);
        assertTrue(tap(CHAT, "Next") instanceof SafetyGate.Verdict.Confirm);
        policy = PhonePolicies.Companion.fromMap(Map.of("confirmMode", "task"), policy);
        tasks.begin(null);
        assertTrue(tap("example.reader", "Next") instanceof SafetyGate.Verdict.Confirm);
        tasks.waive();
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, tap("example.reader", "Next"));
        assertTrue(tap(BANK, "Next") instanceof SafetyGate.Verdict.Refuse);
    }
}
