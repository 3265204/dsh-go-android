package dsh.app.diagnostics

import dsh.app.runtime.RuntimeManifest
import org.json.JSONObject
import org.junit.Assert.*
import org.junit.Test

class RuntimeFootprintTest {
    private fun manifest(): JSONObject {
        fun layer(name: String, bytes: Long, estimate: Long?) = JSONObject()
            .put("asset", "$name.tgz").put("sha256", "a".repeat(64))
            .put("bytes", 128).put("uncompressedBytes", bytes).put("installBytes", estimate)
        return JSONObject().put("schema", 3).put("abi", "arm64-v8a").put("runtimeVersion", "native-test-1234567890abcdef")
            .put("dshVersion", "test").put("nodeVersion", "test")
            .put("layers", JSONObject().put("deps", layer("deps", 600, 8192))
                .put("dsh", layer("dsh", 300, 4096)))
    }

    @Test fun nativeEstimatesIncludeSmallFilesAndNeverExposeTheManifest() {
        val image = manifest().put("uncompressedBytes", 1)
        val summary = DiagnosticsPlugin.manifestSummary(RuntimeManifest.fromJson(image))
        assertEquals(900L, summary["uncompressedBytes"])
        assertEquals(12288L, summary["installBytes"])
        assertEquals(14131L, summary["requiredInstallBytes"])
        assertFalse(summary.containsKey("layers"))
    }

    @Test fun olderLayersWithoutEstimatesUseTheirOwnUnpackedSize() {
        val image = manifest()
        image.getJSONObject("layers").getJSONObject("dsh").remove("installBytes")
        val summary = DiagnosticsPlugin.manifestSummary(RuntimeManifest.fromJson(image))
        assertEquals(8492L, summary["installBytes"])
        assertEquals(9765L, summary["requiredInstallBytes"])
    }
}
