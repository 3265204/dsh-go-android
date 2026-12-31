package dsh.app.runtime

import android.content.Context
import org.json.JSONObject

data class RuntimeArchive(
    val asset: String,
    val bytes: Long,
    val sha256: String,
    val uncompressedBytes: Long,
    val installBytes: Long,
    val officeKit: Boolean = false,
)

internal class RuntimeUpgradeBlocked(reason: String) : IllegalStateException("runtime_upgrade_blocked:$reason")

/** Schema 3 contains exactly two JS layers. The executable always comes from nativeLibraryDir. */
data class RuntimeManifest(
    val runtimeVersion: String,
    val abi: String,
    val archives: List<RuntimeArchive>,
    val dshVersion: String,
    val nodeVersion: String,
    val hasPromptMemory: Boolean = false,
) {
    companion object {
        const val ASSET_DIR = "runtime"

        private fun JSONObject.hasPromptMemory(): Boolean {
            val patches = optJSONArray("dshPatches") ?: return false
            return (0 until patches.length()).any {
                patches.optString(it) == "android-automatic-memory-context.diff"
            }
        }

        fun load(context: Context): RuntimeManifest {
            val text = context.assets.open("$ASSET_DIR/manifest.json").bufferedReader().use { it.readText() }
            return fromJson(JSONObject(text))
        }

        internal fun fromJson(json: JSONObject): RuntimeManifest = try {
            require(json.opt("schema") == 3)
            require(listOf("launch", "rootfs", "rootfsFormat", "rootfsSha256", "upgrade", "directEngine",
                "baseCompatibility").none(json::has))
            val version = json.getString("runtimeVersion")
            val dsh = json.getString("dshVersion")
            val node = json.getString("nodeVersion")
            require(dsh.matches(Regex("[A-Za-z0-9._-]+")) && node.matches(Regex("[A-Za-z0-9._-]+")))
            require(version == "native-$dsh-" + version.takeLast(16) &&
                version.takeLast(16).matches(Regex("[0-9a-f]{16}")))
            val abi = json.getString("abi")
            require(abi == "arm64-v8a" || abi == "x86_64")
            val layers = json.getJSONObject("layers")
            require(layers.length() == 2)
            val archives = listOf("deps", "dsh").map { name ->
                val layer = layers.getJSONObject(name)
                val asset = layer.getString("asset")
                val digest = layer.getString("sha256")
                require(asset == "$name.tgz" && digest.matches(Regex("[a-f0-9]{64}")))
                val bytes = layer.size("bytes")
                val unpacked = layer.size("uncompressedBytes")
                val estimate = if (layer.has("installBytes")) layer.size("installBytes") else unpacked
                require(estimate >= unpacked)
                RuntimeArchive(asset, bytes, digest, unpacked, estimate, name == "dsh" && layer.optBoolean("officeKit"))
            }
            RuntimeManifest(version, abi, archives, dsh, node, json.hasPromptMemory())
        } catch (_: Exception) {
            throw RuntimeUpgradeBlocked("manifest")
        }

        private fun JSONObject.size(key: String): Long {
            val value = get(key)
            require(value is Int || value is Long)
            // Reserve room for summing both layers and applying the install margin.
            return (value as Number).toLong().also { require(it in 1..(Long.MAX_VALUE / 230)) }
        }
    }
}
