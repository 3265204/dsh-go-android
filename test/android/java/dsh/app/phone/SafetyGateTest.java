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

    private static void requireNoWrite(SafetyGate.Verdict verdict) {
        assertTrue(verdict instanceof SafetyGate.Verdict.Refuse);
        assertEquals("verify-target", ((SafetyGate.Verdict.Refuse) verdict).getRule());
    }

    @Test public void byAppUsesVerifiedPackagesInsteadOfActionWords() {
        policy = PhonePolicies.Companion.fromMap(Map.of("confirmMode", "byApp"), policy);
        assertEquals(ConfirmMode.BY_APP, policy.getConfirmMode());
        assertEquals(policy, PhonePolicies.Companion.fromMap(policy.toMap(), new PhonePolicies()));
        tasks.begin(null);
        tasks.approve(CHAT);
        tasks.waive();
        for (String label : List.of("Next", "发送", "删除", "支付", "按钮", "")) {
            assertSame(SafetyGate.Verdict.Allow.INSTANCE, tap(APP, label));
            assertTrue(tap(CHAT, label) instanceof SafetyGate.Verdict.Confirm);
            requireRefused(tap(BANK, label), "deny-list");
        }
        requireOnce(tap(CHAT, "发送"), "sensitive:发送");
        requireOnce(tap(CHAT, "Next"), "every-write");
        requireRefused(tap("com.android.settings", "Next"), "system-page");
        requireNoWrite(tap(null, "Next"));
        requireOnce(tap(null, "发送"), "sensitive:发送");
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, gate.checkWrite(WriteKind.TYPE, target(APP, "Text"),
                APP, null, "test", true, null, null, PhoneScreen.MAIN, null, false, null));
        var secret = new TargetInfo("screen", 1, "input", "", APP, null, true, true, true,
                null, null, null, false, null, null, null, Set.of());
        requireRefused(gate.checkWrite(WriteKind.TYPE, secret, APP, null, "test", false, null, null,
                PhoneScreen.MAIN, null, false, null), "secret-field");
        var tap = new PhoneAction.TapXY("screen", 5, 6, PhoneAction.CoordinateGesture.TAP, null, null, 400L, null);
        var owner = tasks.activeOwner(null);
        var send = target(APP, "发送");
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, gate.checkVisual(tap, new VisualTarget(null, send, false), owner));
        requireOnce(gate.checkVisual(tap, new VisualTarget(null, send, true), owner), "tap_xy");
        requireOnce(gate.checkVisual(tap, new VisualTarget(null, target(CHAT, "发送"), false), owner), "tap_xy");
        requireOnce(gate.confirmation("Open?", null, null, "unknown-app", false), "unknown-app");
    }

    @Test public void byAppCannotBeEnabledMidTaskOrImpliedByExistingModes() {
        assertNull(PhonePolicies.Companion.update(Map.of("confirmMode", "byApp"), policy, () -> true));
        var enabled = PhonePolicies.Companion.update(Map.of("confirmMode", "byApp"), policy, () -> false);
        assertNotNull(enabled);
        assertEquals(ConfirmMode.BY_APP, enabled.getConfirmMode());
        assertEquals(policy, PhonePolicies.Companion.update(Map.of("confirmMode", "always"), enabled, () -> true));
        requireOnce(tap(APP, "删除"), "sensitive:删除");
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
        requireNoWrite(tap(null, "Next"));
        requireNoWrite(tap("invalid", "Next"));
        requireNoWrite(tap(APP, ""));
        requireNoWrite(tap(APP, "按钮"));
        var generic = new TargetInfo("screen", 1, "button", "按钮", APP, null, false, false, false,
                "android:id/button1", null, null, false, null, null, null, Set.of());
        requireNoWrite(gate.checkWrite(WriteKind.TAP, generic, APP, null, null,
                false, null, null, PhoneScreen.MAIN, null, false, null));
        requireOnce(tap(CHAT, "按钮"), "every-write");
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

    @Test public void silentModeAllowsOnlyVerifiedRoutineWritesAndNeverReusesPriorGrants() {
        policy = PhonePolicies.Companion.fromMap(Map.of("confirmMode", "silent"), policy);
        tasks.begin(null);
        tasks.approve(APP);
        tasks.approve(CHAT);
        tasks.waive();
        assertEquals(ConfirmMode.SILENT, policy.getConfirmMode());
        assertEquals("silent", policy.toMap().get("confirmMode"));
        assertEquals(policy, PhonePolicies.Companion.fromMap(policy.toMap(), new PhonePolicies()));
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, tap(APP, "Next"));
        requireRefused(tap(APP, "按钮"), "silent:verify-target");
        requireRefused(tap(null, "Next"), "silent:verify-target");
        requireRefused(tap(CHAT, "Next"), "silent:every-write");
        requireRefused(tap(APP, "发送"), "silent:sensitive");
        requireRefused(tap(BANK, "Next"), "deny-list");
        requireRefused(tap("com.android.settings", "Next"), "system-page");
        requireRefused(gate.checkWrite(WriteKind.TYPE, target(APP, "Text"), APP, null, "test",
                true, null, null, PhoneScreen.MAIN, null, false, null), "silent:submit");
        requireRefused(gate.checkWrite(WriteKind.TAP, target(APP, "Next"), APP, null, null,
                false, null, null, PhoneScreen.MAIN, null, false, (pkg, word) -> true), "silent:retry");
        requireRefused(gate.confirmation("Open?", null, null, "unknown-app", false), "silent:unknown-app");
        requireRefused(gate.confirmation("Insert?", APP, null, "focus_text", true), "silent:focus_text");

        var scope = new VisualScope.Main(new Object(), new Object(), 7, APP);
        var click = new PhoneAction.TapXY("screen", 5, 6, PhoneAction.CoordinateGesture.TAP, null, null, 400L, null);
        var stale = new PhoneAction.TapXY("other-screen", 5, 6, PhoneAction.CoordinateGesture.TAP, null, null, 400L, null);
        var known = new VisualTarget(scope, target(APP, "Next"), false);
        var owner = tasks.activeOwner(null);
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, gate.checkVisual(click, known, owner));
        requireRefused(gate.checkVisual(stale, known, owner), "silent:tap_xy");
        requireRefused(gate.checkVisual(click, new VisualTarget(null, target(APP, "Next"), false), owner), "silent:tap_xy");
        requireRefused(gate.checkVisual(click, new VisualTarget(scope, target(APP, "Next"), true), owner), "silent:tap_xy");

        policy = PhonePolicies.Companion.fromMap(Map.of("confirmMode", "always"), policy);
        requireOnce(tap(CHAT, "Next"), "every-write");
        requireOnce(tap(APP, "发送"), "sensitive:发送");
    }

    private static void requireRefused(SafetyGate.Verdict verdict, String reason) {
        assertTrue(verdict instanceof SafetyGate.Verdict.Refuse);
        assertEquals(reason, ((SafetyGate.Verdict.Refuse) verdict).getRule());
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
