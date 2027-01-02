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
            ConfirmMode.ASK, new PhoneUnlocks(), true, List.of(BANK, CHAT, APP), false);
    private final SafetyGate gate = new SafetyGate(() -> policy, tasks, () -> null, SafetyRules.OWN_PACKAGE,
            PhoneUiText.Companion.getDEFAULT(), "example.debug");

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
        assertEquals(policy, PhonePolicies.Companion.update(Map.of("confirmMode", "ask"), enabled, () -> true));
        assertTrue(tap(APP, "删除") instanceof SafetyGate.Verdict.Confirm);
    }

    @Test public void restrictedAsksForNewAppsAndSensitiveActions() {
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, tap(APP, "Next"));
        assertTrue(tap("example.reader", "Next") instanceof SafetyGate.Verdict.Confirm);
        assertNotNull(gate.checkRead(BANK, null));
        assertNotNull(gate.checkOpen(BANK, null));
        assertTrue(tap(BANK, "Next") instanceof SafetyGate.Verdict.Refuse);
        assertTrue(tap("com.android.settings", "Next") instanceof SafetyGate.Verdict.Refuse);
        assertTrue(tap(CHAT, "Next") instanceof SafetyGate.Verdict.Confirm);
        assertTrue(tap(APP, "发送") instanceof SafetyGate.Verdict.Confirm);
        assertTrue(gate.checkWrite(WriteKind.TYPE, target(APP, "Text"), APP, null, "test",
                true, null, null, PhoneScreen.MAIN, null, false, null) instanceof SafetyGate.Verdict.Confirm);
        requireOnce(gate.checkWrite(WriteKind.TAP, target(APP, "Next"), APP, null, null,
                false, null, null, PhoneScreen.MAIN, null, false, (pkg, word) -> true), "retry");
    }

    @Test public void unknownTargetsAndPerStepRulesCannotReuseApproval() {
        policy = PhonePolicies.Companion.fromMap(Map.of("confirmMode", "byApp"), policy);
        tasks.begin(null);
        tasks.approve(APP);
        requireNoWrite(tap(null, "Next"));
        requireNoWrite(tap("invalid", "Next"));
        requireOnce(tap(CHAT, "按钮"), "every-write");
        requireOnce(gate.checkWrite(WriteKind.TAP_XY, null, APP, null, null,
                false, null, null, PhoneScreen.MAIN, null, false, null), "tap_xy");
        requireOnce(gate.confirmation("Open?", null, null, "unknown-app", false), "unknown-app");
        requireOnce(gate.confirmation("Insert?", CHAT, null, "focus_text", true), "focus_text");
        assertTrue(gate.confirmation("Move?", BANK, null, "move-to-background", false)
                instanceof SafetyGate.Verdict.Refuse);
    }

    @Test public void unrestrictedIgnoresBothListsAndConfirmsNothing() {
        policy = PhonePolicies.Companion.fromMap(Map.of("confirmMode", "unrestricted"), policy);
        assertNull(gate.checkOpen(BANK, null));
        assertNull(gate.checkRead(BANK, null));
        for (String pkg : List.of(BANK, CHAT, APP)) {
            assertSame(SafetyGate.Verdict.Allow.INSTANCE, tap(pkg, "删除"));
            assertSame(SafetyGate.Verdict.Allow.INSTANCE, gate.checkWrite(WriteKind.TYPE, target(pkg, "Text"),
                    pkg, null, "test", true, null, null, PhoneScreen.MAIN, null, false, null));
        }
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, gate.confirmation("Open?", null, null, "unknown-app", false));
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, gate.confirmation("Insert?", CHAT, null, "focus_text", true));
        requireRefused(tap("com.android.settings", "Next"), "system-page");
        for (String pkg : List.of("app.littlefish.android", "app.littlefish.android.test", "app.littlefish.android.run", "example.debug")) {
            requireRefused(gate.checkRead(pkg, null), "own-app");
            requireRefused(gate.checkOpen(pkg, null), "own-app");
            requireRefused(tap(pkg, "Next"), "own-app");
        }
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, tap("app.littlefish.android.other", "Next"));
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
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, tap(BANK, "Next"));
        tasks.stop("test", PhoneTasks.StopSource.USER);
        requireRefused(tap(BANK, "Next"), "deny-list");
    }
}
