package dsh.app.phone.background;

import java.util.List;
import org.junit.Test;
import static dsh.app.phone.background.BackgroundGateStateKt.exchangeRecoveryBlock;
import static org.junit.Assert.*;

public final class SharedRecoveryTest {
    @Test public void noReconnectWithoutConsentOrWhileAnExistingTaskOwnsThePeer() {
        assertEquals("keepDisabled", exchangeRecoveryBlock("binderDied", false, false, true, () -> true));
        assertEquals("taskBound", exchangeRecoveryBlock("binderDied", true, true, true, () -> true));
        assertEquals("notForeground", exchangeRecoveryBlock("exchangeFailed", true, false, false, () -> true));
        assertEquals("inactive", exchangeRecoveryBlock("exchangeFailed", true, false, true, () -> false));
    }

    @Test public void doNotRetryPermissionProtocolOrTransactionErrors() {
        for (var code : List.of("serviceRejected", "identityChanged", "interrupted", "permissionDenied",
                "transactionTooLarge", "protocolMismatch")) {
            assertEquals(code, exchangeRecoveryBlock(code, true, false, true, () -> true));
        }
        for (var code : List.of("binderDied", "exchangeFailed")) {
            assertNull(exchangeRecoveryBlock(code, true, false, true, () -> true));
        }
    }
}
