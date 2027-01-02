package dsh.app.phone.background;

import dsh.app.phone.ConfirmMode;
import dsh.app.phone.PhoneAction;
import dsh.app.phone.PhoneAppIdentity;
import dsh.app.phone.PhonePolicies;
import dsh.app.phone.PhoneScreen;
import dsh.app.phone.PhoneTasks;
import dsh.app.phone.PhoneUiText;
import dsh.app.phone.PhoneUnlocks;
import dsh.app.phone.SafetyGate;
import dsh.app.phone.SafetyRules;
import dsh.app.phone.TargetInfo;
import dsh.app.phone.VisualBounds;
import dsh.app.phone.VisualScope;
import dsh.app.phone.VisualTarget;
import dsh.app.phone.WriteKind;
import dsh.app.phone.a11y.ImageGeometry;
import dsh.app.phone.a11y.ImageObservation;
import dsh.app.phone.a11y.VisualFrame;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import kotlin.Unit;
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

    private static TargetInfo target(Map<String, Object> response, int index, PhoneAppIdentity owner, WriteKind kind) {
        Element node = BackgroundElements.INSTANCE.decode(response::get, false, Set.of(),
                response.containsKey(Proto.ELEMENT_MATCH_VERSION), OWNER).get(index);
        return BackgroundElements.INSTANCE.appTarget("b1", node, owner, "Reader", kind);
    }

    private static SafetyGate.Verdict decide(TargetInfo target, ConfirmMode mode, List<String> deny, List<String> steps) {
        PhonePolicies policy = new PhonePolicies(deny, steps, mode, new PhoneUnlocks(),
                false, List.of(), false);
        SafetyGate gate = new SafetyGate(() -> policy, new PhoneTasks(), () -> null, SafetyRules.OWN_PACKAGE,
                PhoneUiText.Companion.getDEFAULT(), SafetyRules.OWN_PACKAGE);
        return gate.checkWrite(WriteKind.TAP, target, APP, target.getAppLabel(), null, false,
                null, null, PhoneScreen.BACKGROUND, null, false, null);
    }

    private static void requiresNewObservation(TargetInfo target) {
        SafetyGate.Verdict verdict = decide(target, ConfirmMode.BY_APP, List.of(), List.of());
        assertTrue(verdict instanceof SafetyGate.Verdict.Refuse);
        assertEquals("verify-target", ((SafetyGate.Verdict.Refuse) verdict).getRule());
    }

    private static Map<String, Object> editor(int flags) {
        var response = wire(flags | Proto.FLAG_NUMBERED_APP_OWNED);
        response.remove(Proto.NUMBERED_TAP_OWNER_VERSION);
        response.put(Proto.NUMBERED_APP_OWNER_VERSION, BackgroundElements.APP_OWNER_VERSION);
        response.put(Proto.TREE_COMPLETE, true);
        response.put(Proto.A_ROLE, new String[]{"input"});
        response.put(Proto.A_CLASS_NAME, new String[]{"android.widget.EditText"});
        response.put(Proto.A_LABEL, new String[]{""});
        response.put(Proto.A_INPUT_LABEL, new String[]{"Title"});
        return response;
    }

    private static SafetyGate.Verdict type(TargetInfo target, ConfirmMode mode, boolean submit, List<String> steps) {
        var policy = new PhonePolicies(List.of(), steps, mode, new PhoneUnlocks(), false, List.of(), false);
        var gate = new SafetyGate(() -> policy, new PhoneTasks(), () -> null, SafetyRules.OWN_PACKAGE,
                PhoneUiText.Companion.getDEFAULT(), SafetyRules.OWN_PACKAGE);
        return gate.checkWrite(WriteKind.TYPE, target, APP, target.getAppLabel(), "test", submit,
                null, null, PhoneScreen.BACKGROUND, null, false, null);
    }

    @Test public void verifiedPackageAllowsSubmissionOnlyInByAppMode() {
        var response = editor(Proto.FLAG_EDITABLE);
        var field = target(response, 0, OWNER, WriteKind.TYPE);
        assertEquals(APP, field.getPackageName());
        assertNull(target(response, 0, OWNER).getPackageName());
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, type(field, ConfirmMode.BY_APP, false, List.of()));
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, type(field, ConfirmMode.BY_APP, true, List.of()));
        assertTrue(type(field, ConfirmMode.ASK, false, List.of()) instanceof SafetyGate.Verdict.Confirm);
        assertTrue(type(field, ConfirmMode.BY_APP, false, List.of(APP)) instanceof SafetyGate.Verdict.Confirm);
        assertTrue(type(field, ConfirmMode.ASK, true, List.of()) instanceof SafetyGate.Verdict.Confirm);
        assertTrue(type(field, ConfirmMode.UNRESTRICTED, true, List.of()) instanceof SafetyGate.Verdict.Allow);
    }

    @Test public void sensitiveButtonHasSeparatePackageEvidenceNotAnOrdinaryTapGrant() {
        var response = wire(Proto.FLAG_CLICKABLE | Proto.FLAG_SENSITIVE | Proto.FLAG_NUMBERED_APP_OWNED);
        response.put(Proto.NUMBERED_APP_OWNER_VERSION, BackgroundElements.APP_OWNER_VERSION);
        response.put(Proto.TREE_COMPLETE, true);
        response.put(Proto.A_LABEL, new String[]{"发送"});
        assertNull(target(response, 0, OWNER).getPackageName());
        var send = target(response, 0, OWNER, WriteKind.TAP);
        assertEquals(APP, send.getPackageName());
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, decide(send, ConfirmMode.BY_APP, List.of(), List.of()));
        assertTrue(decide(send, ConfirmMode.BY_APP, List.of(APP), List.of()) instanceof SafetyGate.Verdict.Refuse);
        assertTrue(decide(send, ConfirmMode.BY_APP, List.of(), List.of(APP)) instanceof SafetyGate.Verdict.Confirm);
        assertTrue(decide(send, ConfirmMode.ASK, List.of(), List.of()) instanceof SafetyGate.Verdict.Confirm);
    }

    @Test public void unverifiedOrChangedEditorsCannotBorrowAnInputGrant() {
        int editable = Proto.FLAG_EDITABLE;
        var elements = BackgroundElements.INSTANCE;
        assertTrue(elements.canProveAppOwner(APP, WINDOW, APP, 7, editable, BOUNDS));
        assertFalse(elements.canProveAppOwner(APP, null, APP, 7, editable, BOUNDS));
        assertFalse(elements.canProveAppOwner(APP, WINDOW, APP, 8, editable, BOUNDS));
        assertFalse(elements.canProveAppOwner(APP, WINDOW, "foreign.widget", 7, editable, BOUNDS));
        assertFalse(elements.canProveAppOwner(APP, WINDOW, APP, 7, editable, new ElementBounds(102, 8, 120, 20)));
        for (int flags : new int[]{0, editable | Proto.FLAG_SECRET, editable | Proto.FLAG_PASSWORD}) {
            assertFalse(elements.canProveAppOwner(APP, WINDOW, APP, 7, flags, BOUNDS));
            assertNull(target(editor(flags), 0, OWNER, WriteKind.TYPE).getPackageName());
        }
        var response = editor(editable);
        assertNull(target(response, 0, new PhoneAppIdentity(APP, UID + 1), WriteKind.TYPE).getPackageName());
        for (String key : List.of(Proto.NUMBERED_APP_OWNER_VERSION, Proto.TREE_COMPLETE, Proto.TARGET_UID, Proto.OK)) {
            var incomplete = new HashMap<>(response);
            incomplete.remove(key);
            var field = target(incomplete, 0, OWNER, WriteKind.TYPE);
            assertNull(field.getPackageName());
            assertTrue(type(field, ConfirmMode.BY_APP, false, List.of()) instanceof SafetyGate.Verdict.Confirm);
            assertTrue(type(field, ConfirmMode.UNRESTRICTED, false, List.of()) instanceof SafetyGate.Verdict.Allow);
        }
        response.put(Proto.A_MATCH_COUNT, new int[]{2});
        assertNull(target(response, 0, OWNER, WriteKind.TYPE).getPackageName());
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
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, decide(verified, ConfirmMode.BY_APP, List.of(), List.of()));
        assertTrue(decide(verified, ConfirmMode.ASK, List.of(), List.of()) instanceof SafetyGate.Verdict.Confirm);
        assertTrue(decide(verified, ConfirmMode.BY_APP, List.of(APP), List.of()) instanceof SafetyGate.Verdict.Refuse);
        assertTrue(decide(verified, ConfirmMode.BY_APP, List.of(), List.of(APP)) instanceof SafetyGate.Verdict.Confirm);
        for (int i = 1; i < 4; i++) requiresNewObservation(target(response, i, OWNER));
        // Not a numbered tap scope, or a different/stale owning app instance.
        requiresNewObservation(target(response, 0, null));
        requiresNewObservation(target(response, 0, new PhoneAppIdentity(APP, UID + 1)));
    }

    @Test public void optionalProofFailsClosedForLegacyMalformedOrMismatchedReceipts() {
        int proved = nodeFlags(APP, WINDOW.getId(), Proto.FLAG_CLICKABLE);
        Map<String, Object> response = wire(proved);
        response.remove(Proto.NUMBERED_TAP_OWNER_VERSION);
        requiresNewObservation(target(response, 0, OWNER));
        response.put(Proto.NUMBERED_TAP_OWNER_VERSION, 999);
        requiresNewObservation(target(response, 0, OWNER));
        response.put(Proto.NUMBERED_TAP_OWNER_VERSION, BackgroundElements.TAP_OWNER_VERSION);
        response.put(Proto.TARGET_UID, UID + 1);
        requiresNewObservation(target(response, 0, OWNER));
        response.put(Proto.TARGET_UID, UID);
        response.put(Proto.PKG, "foreign.widget");
        requiresNewObservation(target(response, 0, OWNER));
        response.put(Proto.PKG, APP);
        response.put(Proto.A_FLAGS, new int[]{proved, proved});
        requiresNewObservation(target(response, 0, OWNER));
        response.put(Proto.A_FLAGS, new int[]{proved});
        response.put(Proto.OK, false);
        requiresNewObservation(target(response, 0, OWNER));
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

    @Test public void topDialogMustOwnTheActualNativeWindowAndHaveARealActionName() {
        var lower = new BackgroundElements.DialogLayer(6, 1, APP);
        var top = new BackgroundElements.DialogLayer(7, 3, APP);
        var foreign = new BackgroundElements.DialogLayer(8, 4, "example.other");
        assertTrue(BackgroundElements.INSTANCE.ownsTopDialog(APP, 7, List.of(lower, top)));
        assertFalse(BackgroundElements.INSTANCE.ownsTopDialog(APP, 6, List.of(lower, top)));
        assertFalse(BackgroundElements.INSTANCE.ownsTopDialog(APP, 7, List.of(lower, top, foreign)));
        assertFalse(BackgroundElements.INSTANCE.ownsTopDialog(APP, 7, List.of(lower, top,
                new BackgroundElements.DialogLayer(8, 3, APP))));
        assertFalse(BackgroundElements.INSTANCE.ownsTopDialog(APP, 7, List.of(lower, top,
                new BackgroundElements.DialogLayer(8, 2, null))));
        assertFalse(BackgroundElements.INSTANCE.ownsTopDialog(APP, 7, List.of(lower, top, top)));

        var response = wire(nodeFlags(APP, 7, Proto.FLAG_CLICKABLE));
        response.put(Proto.NUMBERED_TAP_OWNER_VERSION, BackgroundElements.DIALOG_TAP_OWNER_VERSION);
        TargetInfo labelled = target(response, 0, OWNER);
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, decide(labelled, ConfirmMode.BY_APP, List.of(), List.of()));
        response.put(Proto.A_LABEL, new String[]{"按钮"});
        response.put(Proto.A_VIEW_ID, new String[]{"android:id/button1"});
        requiresNewObservation(target(response, 0, OWNER));
        assertNull(BackgroundElements.INSTANCE.ordinaryActionLabel("Click"));
        assertNull(BackgroundElements.INSTANCE.ordinaryActionLabel("Confirm payment"));
        assertNull(BackgroundElements.INSTANCE.ordinaryActionLabel("允许"));
        String nextMonth = BackgroundElements.INSTANCE.ordinaryActionLabel("下个月");
        assertEquals("下个月", nextMonth);
        response.put(Proto.A_LABEL, new String[]{nextMonth});
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, decide(target(response, 0, OWNER), ConfirmMode.BY_APP, List.of(), List.of()));
        assertTrue(decide(target(response, 0, OWNER), ConfirmMode.ASK, List.of(), List.of()) instanceof SafetyGate.Verdict.Confirm);
        assertTrue(decide(target(response, 0, OWNER), ConfirmMode.BY_APP, List.of(APP), List.of()) instanceof SafetyGate.Verdict.Refuse);
        assertTrue(decide(target(response, 0, OWNER), ConfirmMode.BY_APP, List.of(), List.of(APP)) instanceof SafetyGate.Verdict.Confirm);
    }

    @Test public void semanticDialogDoesNotRetargetAMovedOrChangedNode() {
        var response = wire(nodeFlags(APP, 7, Proto.FLAG_CLICKABLE));
        response.put(Proto.NUMBERED_TAP_OWNER_VERSION, BackgroundElements.DIALOG_TAP_OWNER_VERSION);
        response.put(Proto.A_LABEL, new String[]{"下个月"});
        var captured = BackgroundElements.INSTANCE.decode(response::get, false, Set.of(), true, OWNER);
        var request = BackgroundTargetMatch.INSTANCE.request(captured.get(0), captured);
        var expected = BackgroundTargetMatch.INSTANCE.expected(request::get);
        assertEquals(expected, BackgroundTargetMatch.INSTANCE.reference(captured.get(0)));
        response.put(Proto.A_NATIVE_BOUNDS, new int[]{5, 8, 44, 20});
        assertNotEquals(expected, BackgroundTargetMatch.INSTANCE.reference(
                BackgroundElements.INSTANCE.decode(response::get, false, Set.of(), true, OWNER).get(0)));
        response.put(Proto.A_NATIVE_BOUNDS, new int[]{5, 8, 39, 20});
        response.put(Proto.A_WINDOW_ID, new int[]{8});
        assertNotEquals(expected, BackgroundTargetMatch.INSTANCE.reference(
                BackgroundElements.INSTANCE.decode(response::get, false, Set.of(), true, OWNER).get(0)));
        response.put(Proto.A_WINDOW_ID, new int[]{7});
        response.put(Proto.A_LABEL, new String[]{"上个月"});
        assertNotEquals(expected, BackgroundTargetMatch.INSTANCE.reference(
                BackgroundElements.INSTANCE.decode(response::get, false, Set.of(), true, OWNER).get(0)));
    }

    @Test public void acceptedImageAndProvenNativeNodePermitOnlyThisRoutineTap() {
        Map<String, Object> response = wire(nodeFlags(APP, WINDOW.getId(), Proto.FLAG_CLICKABLE),
                nodeFlags("foreign.widget", WINDOW.getId(), Proto.FLAG_CLICKABLE));
        BackgroundCoordinateImage image = new BackgroundCoordinateImage();
        image.publishScope("b1", true, "owned-display", OWNER);
        var receipt = new BackgroundCoordinateImage.Receipt("observation", 100, 200);
        image.candidate("b1", receipt, Map.of(1, new VisualBounds(5, 8, 39, 20),
                2, new VisualBounds(45, 8, 70, 20)), List.of(), List.of());
        assertNull(image.targetAt("b1", 15, 12));
        image.accept("b1");
        assertNull(image.acceptedScope("b2"));
        assertNull(image.targetAt("b1", 80, 12));
        var scope = (VisualScope.Background) image.acceptedScope("b1");
        assertNotNull(scope);
        TargetInfo next = target(response, image.targetAt("b1", 15, 12) - 1, scope.getTarget());
        PhoneTasks tasks = new PhoneTasks();
        tasks.begin(null);
        PhonePolicies policy = new PhonePolicies(List.of(), List.of(), ConfirmMode.BY_APP, new PhoneUnlocks(),
                false, List.of(), false);
        SafetyGate gate = new SafetyGate(() -> policy, tasks, () -> null, SafetyRules.OWN_PACKAGE,
                PhoneUiText.Companion.getDEFAULT(), SafetyRules.OWN_PACKAGE);
        var tap = new PhoneAction.TapXY("b1", 15, 12, PhoneAction.CoordinateGesture.TAP, null, null, 400L, null);
        var proved = new VisualTarget(scope, next, false);
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, gate.checkWrite(WriteKind.TAP_XY, next, next.getPackageName(),
                next.getAppLabel(), null, false, null, tap, PhoneScreen.BACKGROUND, proved, false, null));
        assertSame(SafetyGate.Verdict.Allow.INSTANCE, gate.checkVisual(tap, proved, tasks.activeOwner(null)));

        TargetInfo foreign = target(response, image.targetAt("b1", 50, 12) - 1, scope.getTarget());
        var foreignTap = new PhoneAction.TapXY("b1", 50, 12, PhoneAction.CoordinateGesture.TAP, null, null, 400L, null);
        assertTrue(gate.checkVisual(foreignTap, new VisualTarget(scope, foreign, false), tasks.activeOwner(null))
                instanceof SafetyGate.Verdict.Confirm);
        assertNotNull(image.take("b1", ignored -> true));
        assertNull(image.acceptedScope("b1"));
        assertNull(image.targetAt("b1", 15, 12));
    }

    @Test public void acceptedCoordinateStillRequiresTheSameLiveWindowUidAndImage() {
        Object display = new Object();
        var scope = new BackgroundCoordinateObservation.Scope(display, "owned-display", OWNER, true);
        ImageGeometry geometry = new ImageGeometry(0, 0, 1f, 1f, 100, 200);
        var frame = VisualFrame.Companion.capture(1, 1, (line, pixels) -> Unit.INSTANCE);
        var image = new ImageObservation(geometry, 100L, frame, List.of(), true);
        var observation = BackgroundCoordinateObservation.Companion.create("receipt", scope, WINDOW, "tree",
                image, true, false, 101L, null);
        assertNotNull(observation);
        assertTrue(observation.matches(scope, WINDOW, "tree", geometry, 101L, null, null));
        assertFalse(observation.matches(scope, new BackgroundVisualObservation.Window(8, 0, 0, 100, 200),
                "tree", geometry, 101L, null, null));
        assertFalse(observation.matches(new BackgroundCoordinateObservation.Scope(display, "owned-display", OWNER, false),
                WINDOW, "tree", geometry, 101L, null, null));
        assertFalse(observation.matches(new BackgroundCoordinateObservation.Scope(display, "owned-display",
                        new PhoneAppIdentity(APP, UID + 1), true), WINDOW, "tree", geometry, 101L, null, null));
        assertFalse(observation.matches(scope, WINDOW, "changed", geometry, 101L, null, null));
        assertFalse(observation.matches(scope, WINDOW, "tree", geometry, 90_101L, null, null));
    }
}
