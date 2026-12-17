package dsh.app.diagnostics;

import java.util.Map;
import org.junit.Test;

import static org.junit.Assert.*;

public final class ModelEvidenceTest {
    @Test public void modelDataIsRebuiltNotCopied() {
        var row = EvidenceStore.Companion.sanitize("modelEvents", Map.of(
            "stage", "hostRetry", "outcome", "scheduled", "code", "RATE_LIMIT", "retry", 1,
            "maxRetries", 3L, "delayMs", 400L, "status", 429, "selection", "private-model",
            "message", "private-prompt", "retryId", "private-id"), 123L);
        assertNotNull(row);
        assertEquals("other", row.get("selection"));
        assertEquals(429, row.get("status"));
        assertEquals(400, row.get("delayMs"));
        assertEquals(123L, row.get("at"));
        assertFalse(row.toString().contains("private"));
    }

    @Test public void unknownFailureDoesNotLeakFreeformCodesOrInventFacts() {
        var row = ModelEvidence.INSTANCE.sanitize(Map.of(
            "stage", "turn", "outcome", "failed", "code", "PRIVATE_CREDENTIAL",
            "retry", -5, "delayMs", 1.5, "status", 600, "group", Long.MAX_VALUE), 5L);
        assertEquals(Map.of("at", 5L, "stage", "turn", "outcome", "failed", "code", "UNKNOWN"), row);
        assertNull(ModelEvidence.INSTANCE.sanitize(Map.of("stage", "turn", "outcome", "scheduled"), 1L));
        assertNull(ModelEvidence.INSTANCE.sanitize(Map.of("stage", "turn", "outcome", "failed"), -1L));
    }
}
