package dsh.app.phone.background;

import android.os.IBinder;
import java.lang.reflect.Proxy;
import java.util.List;
import java.util.Map;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicReference;
import kotlin.Unit;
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

    // No Binder IPC/Android runtime on the JVM. Also fail if the lifecycle lock starts pinging again.
    private static IBinder binder() {
        return binder(new AtomicBoolean(true));
    }

    private static IBinder binder(AtomicBoolean alive) {
        return (IBinder) Proxy.newProxyInstance(IBinder.class.getClassLoader(), new Class<?>[]{IBinder.class},
            (proxy, method, args) -> {
                if (method.getName().equals("isBinderAlive")) return alive.get();
                throw new AssertionError(method.getName());
            });
    }

    private final AtomicReference<IBinder> server = new AtomicReference<>(binder());
    private final AtomicBoolean wanted = new AtomicBoolean(true);
    private final AtomicInteger losses = new AtomicInteger();
    private final AtomicReference<PrivilegedChannel> reported = new AtomicReference<>();
    private final AtomicReference<String> reasonCode = new AtomicReference<>();

    private ShizukuBinding start() {
        var owner = new ShizukuBinding(this, server.get(), server::get, wanted::get,
            (binding, peer, reason) -> {
                reported.set(peer);
                reasonCode.set(reason);
                losses.incrementAndGet();
                return Unit.INSTANCE;
            });
        assertTrue(owner.begin());
        return owner;
    }

    private static PrivilegedChannel peer() {
        return (PrivilegedChannel) Proxy.newProxyInstance(PrivilegedChannel.class.getClassLoader(),
            new Class<?>[]{PrivilegedChannel.class}, (proxy, method, args) -> {
                if (method.getName().equals("close")) return null;
                throw new AssertionError(method.getName());
            });
    }

    @Test public void exchangeLossReportsOnceWithoutMaskingLaterSdkCleanup() {
        var owner = start();
        var live = peer();
        owner.setChannel(live);
        assertFalse(owner.claimExchangeLoss(peer()));
        assertTrue(owner.claimExchangeLoss(live));
        assertFalse(owner.claimExchangeLoss(live));
        owner.onServiceDisconnected(null);
        assertNull(reported.get());
        assertNull(owner.getChannel());
        assertEquals(1, losses.get());
        assertFalse(owner.claimExchangeLoss(live));
    }

    @Test public void sdkFirstReportsTheCurrentChannelButAnIntentionalCloseDoesNot() {
        var owner = start();
        var live = peer();
        owner.setChannel(live);
        server.set(binder());
        owner.serverChanged();
        assertSame(live, reported.get());
        assertEquals("serverChanged", reasonCode.get());
        assertFalse(owner.claimExchangeLoss(live));
        var cancelled = start();
        cancelled.setChannel(live);
        cancelled.close("cancelled");
        cancelled.onServiceDisconnected(null);
        assertFalse(cancelled.claimExchangeLoss(live));
        assertEquals(1, losses.get());
    }

    @Test public void lateServerDeathDoesNotCancelReplacement() {
        var first = start();
        server.set(null);
        first.serverChanged();
        server.set(binder());
        var second = start();
        var remote = binder();
        second.onServiceConnected(null, remote);
        second.serverChanged(); // delayed SDK death callback reads the new owner and live server
        first.onServiceDisconnected(null);
        first.onServiceConnected(null, binder());
        assertNull(first.getService());
        assertEquals("binderDied", first.blocked());
        assertSame(remote, second.getService());
        assertNull(second.blocked());
        assertEquals(1, losses.get());
    }

    @Test public void replacementWithoutDeathInvalidatesOnlyPriorOwner() {
        var first = start();
        first.onServiceConnected(null, binder());
        server.set(binder()); // replacement while a PROBE is in flight
        assertEquals("binderDied", first.blocked()); // even before the queued receipt callback
        first.serverChanged();
        first.serverChanged();
        assertEquals(1, losses.get());
        assertNull(start().blocked());
    }

    @Test(timeout = 2000) public void lostServiceWakesWaiterWithoutInterruptingRetry() {
        var owner = start();
        owner.onBindingDied(null);
        assertTrue(owner.await());
        assertFalse(Thread.currentThread().isInterrupted());
        assertEquals("binderDied", owner.blocked());
        assertEquals(1, losses.get());
    }

    @Test public void cancellationAndNullBindingAreTerminalForThatRequest() {
        var cancelled = start();
        wanted.set(false);
        assertEquals("cancelled", cancelled.blocked());
        cancelled.close("cancelled");
        wanted.set(true);
        cancelled.onServiceConnected(null, binder());
        assertNull(cancelled.getService());
        assertEquals("cancelled", cancelled.blocked());
        var empty = start();
        empty.onNullBinding(null);
        empty.onServiceConnected(null, binder());
        assertTrue(empty.await());
        assertNull(empty.getService());
        assertEquals("noBinder", empty.blocked());
    }

    @Test public void cleanupIsPerAttemptAndFailureStillAttemptsRemoval() {
        var first = new ShizukuCleanup();
        var second = new ShizukuCleanup();
        var removals = new AtomicInteger();
        first.complete(ShizukuBindingKt.shizukuUnbind(
            () -> { throw new IllegalStateException(); },
            () -> { removals.incrementAndGet(); return Unit.INSTANCE; }));
        assertEquals(1, removals.get());
        assertEquals("unbindFailed", first.await(0, TimeUnit.MILLISECONDS));
        assertEquals("unbindTimeout", second.await(0, TimeUnit.MILLISECONDS));
        second.complete(null);
        assertNull(second.await(0, TimeUnit.MILLISECONDS));
    }

    @Test public void sdkDeathRetiresGoneServiceWithoutRecreatingTheSdkCallback() {
        var owner = start();
        var alive = new AtomicBoolean(true);
        owner.onServiceConnected(null, binder(alive));
        owner.setWorking(false);
        var live = peer();
        owner.setChannel(live);

        alive.set(false);
        owner.onServiceDisconnected(null);
        server.set(binder());
        var retired = owner.retireService(() -> { throw new AssertionError("detach"); },
            () -> { throw new AssertionError("remove"); });
        assertNull(retired.getFailure());
        assertNull(retired.getAwaitDeath());
        assertSame(live, reported.get());
        assertEquals("serviceDisconnected", reasonCode.get());
        assertNull(owner.getChannel());
        var replacement = start();
        replacement.onServiceConnected(null, binder());
        owner.onServiceDisconnected(null);
        assertNull(replacement.blocked());
        assertEquals(1, losses.get());
    }

    @Test public void restartDuringBindRetriesDetachWithoutRemovingReplacement() {
        var alive = new AtomicBoolean(true);
        server.set(binder(alive));
        var owner = start();
        alive.set(false);
        server.set(null);
        owner.serverChanged();
        var calls = new AtomicInteger();
        kotlin.jvm.functions.Function0<Unit> detach = () -> {
            if (calls.incrementAndGet() == 1) throw new IllegalStateException();
            return Unit.INSTANCE;
        };
        var removes = new AtomicInteger();
        kotlin.jvm.functions.Function0<Unit> remove = () -> { removes.incrementAndGet(); return Unit.INSTANCE; };
        assertEquals("unbindFailed", owner.retireService(detach, remove).getFailure());
        assertEquals(0, calls.get());
        server.set(binder());
        assertEquals("unbindFailed", owner.retireService(detach, remove).getFailure());
        assertNull(owner.retireService(detach, remove).getFailure());
        assertEquals(2, calls.get());
        assertEquals(0, removes.get());
    }

    @Test public void restartWaitsForLivePeerButDoesNotRequireSdkDeathReceipt() {
        var alive = new AtomicBoolean(true);
        server.set(binder(alive));
        var owner = start();
        var serviceAlive = new AtomicBoolean(true);
        owner.onServiceConnected(null, binder(serviceAlive));
        alive.set(false);
        server.set(binder());
        owner.serverChanged();
        var calls = new AtomicInteger();
        kotlin.jvm.functions.Function0<Unit> detach = () -> { calls.incrementAndGet(); return Unit.INSTANCE; };
        var removes = new AtomicInteger();
        kotlin.jvm.functions.Function0<Unit> remove = () -> { removes.incrementAndGet(); return Unit.INSTANCE; };
        assertEquals("unbindFailed", owner.retireService(detach, remove).getFailure());
        assertEquals(0, calls.get());
        serviceAlive.set(false);
        assertNull(owner.retireService(detach, remove).getFailure());
        assertEquals(1, calls.get());
        assertEquals(0, removes.get());
    }

    @Test public void managerReplacementDoesNotProveTheOwnedServiceDied() {
        var owner = start();
        var alive = new AtomicBoolean(true);
        owner.onServiceConnected(null, binder(alive));
        owner.setWorking(false);
        server.set(binder());
        owner.serverChanged();
        var calls = new AtomicInteger();
        var one = owner.retireService(() -> { calls.incrementAndGet(); return Unit.INSTANCE; },
            () -> { calls.incrementAndGet(); return Unit.INSTANCE; });
        assertEquals("unbindFailed", one.getFailure());
        assertEquals(0, calls.get());

        // Late SDK receipt must wake the retired owner rather than its replacement.
        alive.set(false);
        owner.onServiceDisconnected(null);
        assertEquals(2, losses.get());
        assertNull(reported.get());
        var two = owner.retireService(() -> { calls.incrementAndGet(); return Unit.INSTANCE; },
            () -> { calls.incrementAndGet(); return Unit.INSTANCE; });
        assertNull(two.getFailure());
        assertNull(two.getAwaitDeath());
        assertEquals(0, calls.get());
    }

    @Test public void removalAckDoesNotReleaseTagBeforeOwnedBinderDies() {
        var owner = start();
        var alive = new AtomicBoolean(true);
        var service = binder(alive);
        owner.onServiceConnected(null, service);
        owner.close("cancelled");
        var calls = new AtomicInteger();
        var one = owner.retireService(() -> { calls.incrementAndGet(); return Unit.INSTANCE; },
            () -> { calls.incrementAndGet(); return Unit.INSTANCE; });
        assertNull(one.getFailure());
        assertSame(service, one.getAwaitDeath());
        assertEquals(2, calls.get());

        alive.set(false);
        var two = owner.retireService(() -> { calls.incrementAndGet(); return Unit.INSTANCE; },
            () -> { calls.incrementAndGet(); return Unit.INSTANCE; });
        assertNull(two.getFailure());
        assertNull(two.getAwaitDeath());
        assertEquals(2, calls.get());
    }

    @Test public void failedDetachWaitsForTheActualSdkCallbackEvenWithADeadPeer() {
        var owner = start();
        owner.onServiceConnected(null, binder(new AtomicBoolean(false)));
        owner.close("cancelled");
        var detach = new AtomicInteger();
        var remove = new AtomicInteger();
        var one = owner.retireService(() -> { detach.incrementAndGet(); throw new IllegalStateException(); },
            () -> { remove.incrementAndGet(); return Unit.INSTANCE; });
        assertEquals("unbindFailed", one.getFailure());
        assertEquals(1, detach.get());
        assertEquals(1, remove.get());

        owner.onServiceDisconnected(null);
        var two = owner.retireService(() -> { detach.incrementAndGet(); return Unit.INSTANCE; },
            () -> { remove.incrementAndGet(); return Unit.INSTANCE; });
        assertNull(two.getFailure());
        assertNull(two.getAwaitDeath());
        assertEquals(1, detach.get());
        assertEquals(1, remove.get());
    }

    @Test public void aServerReplacedBetweenDetachAndRemoveIsNotUsedForRemoval() {
        var owner = start();
        owner.onServiceConnected(null, binder());
        owner.close("cancelled");
        var removals = new AtomicInteger();
        var result = owner.retireService(() -> { server.set(binder()); return Unit.INSTANCE; },
            () -> { removals.incrementAndGet(); return Unit.INSTANCE; });
        assertEquals("unbindFailed", result.getFailure());
        assertEquals(0, removals.get());
    }
}
