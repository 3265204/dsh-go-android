package dsh.app.phone.background;

import java.io.*;
import java.util.List;
import java.util.concurrent.*;
import kotlin.Unit;
import org.junit.Test;
import static java.util.concurrent.TimeUnit.SECONDS;
import static org.junit.Assert.*;

public final class RootConnectionTest {
    @Test public void onlyCurrentLiveHandshakeCanPublish() {
        RootState state = new RootState();
        assertNull(state.beginIfAllowed(() -> false));
        long cancelled = state.begin();
        state.disconnect();
        long current = state.begin();
        assertFalse(state.finish(cancelled, null, true));
        assertTrue(state.current(current));
        assertFalse(state.finish(current, null, false));
        assertFalse(state.status().getConnected());
        assertEquals("rootDisconnected", state.status().getReasonCode());
        assertFalse(state.finish(state.begin(), "rootIdentityMismatch", true));
        assertEquals("rootIdentityMismatch", state.status().getReasonCode());
        assertTrue(state.finish(state.begin(), null, true));
        assertFalse(state.finish(current, "rootTimeout", false));
        assertTrue(state.status().getConnected());
    }

    @Test(timeout = 6000) public void cancellationWakesCallerEvenIfPipeIgnoresInterrupts() throws Exception {
        BlockingRead blocked = new BlockingRead();
        ExecutorService caller = Executors.newSingleThreadExecutor();
        try (RootProcess process = fakePipe(blocked)) {
            Future<String> result = caller.submit(() -> assertThrows(IOException.class,
                () -> process.exchange(new byte[0], 30_000)).getMessage());
            assertTrue(blocked.reading.await(2, SECONDS));
            process.close();
            assertEquals("rootCancelled", result.get(2, SECONDS));
            assertFalse(process.alive());
        } finally {
            blocked.release.countDown();
            caller.shutdownNow();
        }
    }

    @Test(timeout = 6000) public void idleEofRetiresWithoutWaitingForAnotherRequest() throws Exception {
        CountDownLatch retired = new CountDownLatch(1);
        try (RootProcess process = fakePipe(handshake())) {
            process.exchange(new byte[0], 2000);
            process.installMux("unused", () -> { retired.countDown(); return Unit.INSTANCE; });
            assertTrue(retired.await(2, SECONDS));
            assertFalse(process.getDeadlineExpired());
        }
    }

    @Test(timeout = 6000) public void explicitCloseIsNotAnUnexpectedDisconnect() throws Exception {
        BlockingRead blocked = new BlockingRead();
        CountDownLatch retired = new CountDownLatch(1);
        try (RootProcess process = fakePipe(new SequenceInputStream(handshake(), blocked))) {
            process.exchange(new byte[0], 2000);
            FramedMuxSession<?> mux = process.installMux("unused", () -> {
                retired.countDown();
                return Unit.INSTANCE;
            });
            assertTrue(blocked.reading.await(2, SECONDS));
            process.close();
            assertFalse(mux.alive());
            assertEquals(1, retired.getCount());
        } finally { blocked.release.countDown(); }
    }

    @Test(timeout = 6000) public void terminalCauseIsSharedByTimeoutAndReaderCleanup() throws Exception {
        BlockingRead blocked = new BlockingRead();
        CountDownLatch retired = new CountDownLatch(1);
        try (FramedMuxSession<byte[]> mux = new FramedMuxSession<>(blocked, OutputStream.nullOutputStream(),
                bytes -> new FramedMuxSession.Reply<>(1L, bytes),
                () -> { retired.countDown(); return Unit.INSTANCE; }, 50L)) {
            mux.start();
            assertTrue(blocked.reading.await(2, SECONDS));
            IOException failure = assertThrows(IOException.class, () -> mux.exchange(id -> new byte[0]));
            assertEquals("rootTimeout", failure.getMessage());
            assertTrue(retired.await(2, SECONDS));
            assertTrue(mux.getDeadlineExpired());
        } finally { blocked.release.countDown(); }
    }

    private static InputStream handshake() throws IOException {
        ByteArrayOutputStream bytes = new ByteArrayOutputStream();
        bytes.write(Frames.INSTANCE.getMAGIC());
        Frames.INSTANCE.write(bytes, new byte[]{1});
        return new ByteArrayInputStream(bytes.toByteArray());
    }

    // All pipes are in-memory. No OS process, authorization or display is involved.
    private static RootProcess fakePipe(InputStream input) {
        return RootProcess.Companion.launch(List.of(), ignored -> new Process() {
            @Override public InputStream getInputStream() { return input; }
            @Override public InputStream getErrorStream() { return InputStream.nullInputStream(); }
            @Override public OutputStream getOutputStream() { return OutputStream.nullOutputStream(); }
            @Override public int waitFor() { return 0; }
            @Override public int exitValue() { throw new IllegalThreadStateException(); }
            @Override public void destroy() {}
        });
    }

    private static final class BlockingRead extends InputStream {
        final CountDownLatch reading = new CountDownLatch(1);
        final CountDownLatch release = new CountDownLatch(1);
        @Override public int read() {
            reading.countDown();
            for (;;) {
                try { release.await(); return -1; }
                catch (InterruptedException ignored) { /* Native pipe still waiting. */ }
            }
        }
    }
}
