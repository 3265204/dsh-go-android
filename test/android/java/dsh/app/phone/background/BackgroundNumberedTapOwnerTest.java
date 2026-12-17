package dsh.app.phone.background;

import dsh.app.phone.ConfirmMode;
import dsh.app.phone.PhoneAppIdentity;
import dsh.app.phone.PhonePolicies;
import dsh.app.phone.PhoneScreen;
import dsh.app.phone.PhoneTasks;
import dsh.app.phone.PhoneUiText;
import dsh.app.phone.PhoneUnlocks;
import dsh.app.phone.SafetyGate;
import dsh.app.phone.TargetInfo;
import dsh.app.phone.WriteKind;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import org.junit.Test;

import static org.junit.Assert.*;

public final class BackgroundNumberedTapOwnerTest {
    private static final String APP = "example.reader";
    private static final int UID = 10123;
    private static final PhoneAppIdentity OWNER = new PhoneAppIdentity(APP, UID);
    private static final BackgroundVisualObservation.Window WINDOW =
            new BackgroundVisualObservation.Window(7, 0, 0, 100, 200);
    private static final ElementBounds BOUNDS = new ElementBounds(5, 8, 39, 20);

    private static int nodeFlags(String nodePackage, Integer nodeWindow, int flags) {
        return flags | (BackgroundElements.INSTANCE.canProveTapOwner(APP, WINDOW,
                nodePackage, nodeWindow, flags, BOUNDS) ? Proto.FLAG_NUMBERED_TAP_OWNED : 0);
    }

    private static Map<String, Object> wire(int... flags) {
        Map<String, Object> m = new HashMap<>();
        m.put(Proto.OK, true);
        m.put(Proto.TARGET_IDENTITY_VERSION, 1);
        m.put(Proto.PKG, APP);
        m.put(Proto.TARGET_UID, UID);
        m.put(Proto.COUNT, flags.length);
        m.put(Proto.ELEMENT_MATCH_VERSION, BackgroundTargetMatch.VERSION);
        m.put(Proto.NUMBERED_TAP_OWNER_VERSION, BackgroundElements.TAP_OWNER_VERSION);
        m.put(Proto.A_FLAGS, flags);
        String[] role = new String[flags.length], label = new String[flags.length];
        String[] hashes = new String[flags.length], classes = new String[flags.length];
        int[] windows = new int[flags.length], checked = new int[flags.length], counts = new int[flags.length];
        int[] bounds = new int[flags.length * 4];
        for (int i = 0; i < flags.length; i++) {
            role[i] = "button";
            label[i] = "Next";
            hashes[i] = "nativeLabel";
            classes[i] = "android.widget.Button";
            windows[i] = WINDOW.getId();
            checked[i] = -1;
            counts[i] = flags.length;
            bounds[4 * i] = BOUNDS.getLeft();
            bounds[4 * i + 1] = BOUNDS.getTop();
            bounds[4 * i + 2] = BOUNDS.getRight();
            bounds[4 * i + 3] = BOUNDS.getBottom();
        }
        m.put(Proto.A_ROLE, role);
        m.put(Proto.A_LABEL, label);
        m.put(Proto.A_LABEL_HASH, hashes);
        m.put(Proto.A_CLASS_NAME, classes);
        m.put(Proto.A_WINDOW_ID, windows);
        m.put(Proto.A_CHECKED, checked);
        m.put(Proto.A_MATCH_COUNT, counts);
        m.put(Proto.A_NATIVE_BOUNDS, bounds);
        return m;
    }

    private static TargetInfo target(Map<String, Object> response, int index, PhoneAppIdentity forTap) {
        Element node = BackgroundElements.INSTANCE.decode(response::get, false, Set.of(),
                response.containsKey(Proto.ELEMENT_MATCH_VERSION), OWNER).get(index);
        return BackgroundElements.INSTANCE.target("b1", node, forTap, "Reader");
    }

    private static SafetyGate.Verdict decide(TargetInfo target, ConfirmMode mode, List<String> deny, List<String> steps) {
        PhonePolicies policy = new PhonePolicies(deny, steps, mode, new PhoneUnlocks(),
                false, List.of(), false);
        SafetyGate gate = new SafetyGate(() -> policy, new PhoneTasks(), () -> null, "dsh.go.android",
                PhoneUiText.Companion.getDEFAULT(), "dsh.go.android");
        return gate.checkWrite(WriteKind.TAP, target, APP, target.getAppLabel(), null, false,
                null, null, PhoneScreen.BACKGROUND, null, false, null);
    }

    private static void requiresOneApproval(TargetInfo target, String reason) {
        SafetyGate.Verdict verdict = decide(target, ConfirmMode.ALWAYS, List.of(), List.of());
        assertTrue(verdict instanceof SafetyGate.Verdict.Confirm);
        SafetyGate.Verdict.Confirm confirm = (SafetyGate.Verdict.Confirm) verdict;
        assertEquals(reason, confirm.getReason());
        assertFalse(confirm.getRequest().getAllowRound());
    }

    @Test public void onlyActualNativeNodeOfTheCapturedAppSkipsRoutineConfirmation() {
        Map<String, Object> response = wire(
                nodeFlags(APP, WINDOW.getId(), Proto.FLAG_CLICKABLE),
                nodeFlags("foreign.widget", WINDOW.getId(), Proto.FLAG_CLICKABLE),
                nodeFlags(null, WINDOW.getId(), Proto.FLAG_CLICKABLE),
                nodeFlags(APP, WINDOW.getId() + 1, Proto.FLAG_CLICKABLE));
        TargetInfo verified = target(response, 0, OWNER);
        assertEquals(APP, verified.getPackageName());
        assertEquals("Reader", verified.getAppLabel());
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, decide(verified, ConfirmMode.ALWAYS, List.of(), List.of()));
        assertTrue(decide(verified, ConfirmMode.ASK, List.of(), List.of()) instanceof SafetyGate.Verdict.Confirm);
        assertTrue(decide(verified, ConfirmMode.ALWAYS, List.of(APP), List.of()) instanceof SafetyGate.Verdict.Refuse);
        assertTrue(decide(verified, ConfirmMode.ALWAYS, List.of(), List.of(APP)) instanceof SafetyGate.Verdict.Confirm);
        for (int i = 1; i < 4; i++) requiresOneApproval(target(response, i, OWNER), "verify-target");
        // Not a numbered tap scope, or a different/stale owning app instance.
        requiresOneApproval(target(response, 0, null), "verify-target");
        requiresOneApproval(target(response, 0, new PhoneAppIdentity(APP, UID + 1)), "verify-target");
    }

    @Test public void optionalProofFailsClosedForLegacyMalformedOrMismatchedReceipts() {
        int proved = nodeFlags(APP, WINDOW.getId(), Proto.FLAG_CLICKABLE);
        Map<String, Object> response = wire(proved);
        response.remove(Proto.NUMBERED_TAP_OWNER_VERSION);
        requiresOneApproval(target(response, 0, OWNER), "verify-target");
        response.put(Proto.NUMBERED_TAP_OWNER_VERSION, 2);
        requiresOneApproval(target(response, 0, OWNER), "verify-target");
        response.put(Proto.NUMBERED_TAP_OWNER_VERSION, BackgroundElements.TAP_OWNER_VERSION);
        response.put(Proto.TARGET_UID, UID + 1);
        requiresOneApproval(target(response, 0, OWNER), "verify-target");
        response.put(Proto.TARGET_UID, UID);
        response.put(Proto.PKG, "foreign.widget");
        requiresOneApproval(target(response, 0, OWNER), "verify-target");
        response.put(Proto.PKG, APP);
        response.put(Proto.A_FLAGS, new int[]{proved, proved});
        requiresOneApproval(target(response, 0, OWNER), "verify-target");
        response.put(Proto.A_FLAGS, new int[]{proved});
        response.put(Proto.OK, false);
        requiresOneApproval(target(response, 0, OWNER), "verify-target");
    }

    @Test public void freshNodeCheckRefusesUnsafeOrDisplacedNodes() {
        assertFalse(BackgroundElements.INSTANCE.canProveTapOwner(APP, null, APP, 7, Proto.FLAG_CLICKABLE, BOUNDS));
        assertFalse(BackgroundElements.INSTANCE.canProveTapOwner(APP, WINDOW, APP, 8, Proto.FLAG_CLICKABLE, BOUNDS));
        assertFalse(BackgroundElements.INSTANCE.canProveTapOwner(APP, WINDOW, APP, 7,
                Proto.FLAG_CLICKABLE, new ElementBounds(101, 101, 125, 130)));
        for (int flag : new int[]{Proto.FLAG_PASSWORD, Proto.FLAG_SECRET, Proto.FLAG_SENSITIVE, Proto.FLAG_EDITABLE}) {
            assertFalse(BackgroundElements.INSTANCE.canProveTapOwner(APP, WINDOW, APP, 7,
                    Proto.FLAG_CLICKABLE | flag, BOUNDS));
        }
    }
}
