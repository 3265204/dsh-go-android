package dsh.app.phone.background;

import java.util.List;
import java.util.Map;
import java.util.concurrent.atomic.AtomicInteger;
import org.junit.Test;
import static dsh.app.phone.background.BackgroundGateStateKt.checkSelectedChannel;
import static org.junit.Assert.*;

public final class ShizukuConnectionTest {
    private static Map<?, ?> status(boolean connected, boolean granted, String reason) {
        return BackgroundControlKt.buildBackgroundStatusSnapshot(
            "shizuku", true, false, false, false, "portrait", Map.of(), connected,
            () -> new ShizukuStatus(true, true, granted, "shizuku", true),
            () -> new AdbStatus(false, false, false), RootStatus::new,
            state -> state.getGranted() ? null : "denied", a -> null, r -> null, () -> reason,
            (expected, actual) -> "mismatch", () -> "unavailable", Enum::name, () -> "legacy"
        ).getMap();
    }

    @Test public void permissionOrClearedErrorIsNotAConnection() {
        Map<?, ?> waiting = status(false, true, null);
        assertEquals(true, waiting.get("ready")); // Keep the existing lazy background route.
        assertEquals(false, ((Map<?, ?>) waiting.get("privileged")).get("ready"));
        assertEquals(true, ((Map<?, ?>) status(true, true, null).get("privileged")).get("ready"));
        assertEquals(false, ((Map<?, ?>) status(true, false, null).get("privileged")).get("ready"));
        assertEquals("probe", ((Map<?, ?>) status(false, true, "probe").get("privileged")).get("reason"));
    }

    @Test public void lostServiceRebindsOnlyOnceAcrossAllStages() {
        for (String first : List.of("binderDied", "noBinder", "protocolMismatch")) {
            AtomicInteger attempts = new AtomicInteger();
            assertNull(checkSelectedChannel(true, () -> true, () -> attempts.incrementAndGet() == 1 ? first : null));
            assertEquals(2, attempts.get());
            attempts.set(0);
            assertEquals("binderDied", checkSelectedChannel(true, () -> true,
                () -> attempts.incrementAndGet() == 1 ? first : "binderDied"));
            assertEquals(2, attempts.get());
        }
    }

    @Test public void noRetryAfterCancellationOrRefusal() {
        for (String failure : List.of("binderDied", "permissionDenied", "serviceRejected", "probeRejected",
                "muxFailed", "cancelled", "interrupted", "bindingBusy", "unbindFailed", "bindTimeout")) {
            AtomicInteger attempts = new AtomicInteger();
            assertEquals(failure, checkSelectedChannel(true, () -> !failure.equals("binderDied"),
                () -> { attempts.incrementAndGet(); return failure; }));
            assertEquals(1, attempts.get());
        }
        assertEquals("serviceRejected", ShizukuStarterKt.shizukuFailure("bindFailed",
            new RuntimeException(new SecurityException())));
    }
}
