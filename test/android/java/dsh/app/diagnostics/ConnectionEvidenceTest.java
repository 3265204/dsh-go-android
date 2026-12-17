package dsh.app.diagnostics;

import java.io.IOException;
import java.nio.file.Files;
import java.util.HashMap;
import java.util.Map;
import org.junit.Rule;
import org.junit.Test;
import org.junit.rules.TemporaryFolder;
import static org.junit.Assert.*;

public final class ConnectionEvidenceTest {
    @Rule public final TemporaryFolder temp = new TemporaryFolder();
    private static final Map<String, String> LOST = Map.of(
        "mode", "shizuku", "phase", "disconnect", "reason", "binderDied", "outcome", "closed");

    @Test public void processRestartRetainsOnlyBoundedConnectionMetadata() throws IOException {
        var directory = temp.newFolder();
        var out = new EvidenceStore(directory);
        var raw = new HashMap<>(LOST);
        raw.put("body", "PRIVATE_INPUT");
        raw.put("taskId", "PRIVATE_ID");
        for (int i = 0; i < 45; i++) out.append("connectionEvents", raw, i);
        var reloaded = new EvidenceStore(directory);
        var events = reloaded.read("connectionEvents");
        assertEquals(40, events.size());
        assertEquals(5L, events.get(0).get("at"));
        assertEquals(44L, events.get(39).get("at"));
        assertEquals(5, events.get(0).size());
        var file = directory.toPath().resolve("connectionEvents.json");
        assertTrue(Files.size(file) <= EvidenceStore.MAX_FILE_BYTES);
        assertFalse(new String(Files.readAllBytes(file), java.nio.charset.StandardCharsets.UTF_8).contains("PRIVATE_"));
        assertTrue(reloaded.read("modelEvents").isEmpty());
        assertTrue(reloaded.read("appErrors").isEmpty());
    }

    @Test public void unknownFieldsCannotBecomeErrorDescriptions() throws IOException {
        var store = new EvidenceStore(temp.newFolder());
        for (var key : LOST.keySet()) {
            var forged = new HashMap<>(LOST);
            forged.put(key, "PRIVATE_APP_IDENTIFIER");
            assertThrows(IllegalArgumentException.class, () -> store.append("connectionEvents", forged, 1));
        }
        assertThrows(IllegalArgumentException.class, () -> store.append("connectionEvents", LOST, Long.MAX_VALUE));
        assertThrows(IllegalArgumentException.class, () -> store.read("../other"));
        assertTrue(store.read("connectionEvents").isEmpty());
    }
}
