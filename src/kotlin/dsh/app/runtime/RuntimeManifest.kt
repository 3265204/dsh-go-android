package dsh.app.runtime

import android.content.Context
import org.json.JSONObject

data class RuntimeArchive(
    val asset: String,
    val bytes: Long,
    val sha256: String?,
    val uncompressedBytes: Long,
    val installBytes: Long = uncompressedBytes,
)

/**
 * The assets for one ABI. Schema 3 holds Android-native Node and two JS layers.
 */
data class RuntimeManifest(
    val runtimeVersion: String,
    val abi: String,
    /** Legacy rootfs, or base followed by engine. Upgrades only need the final archive. */
    val archives: List<RuntimeArchive>,
    val dshVersion: String,
    val nodeVersion: String,
    /** proot argv template; placeholders are expanded by [LaunchSpec]. */
    val launchArgv: List<String>,
    val launchEnv: Map<String, String>,
    val raw: JSONObject,
) {
    val hasPromptMemory = raw.hasPromptMemory()
    val nativeEngine: Boolean get() = raw.optInt("schema", 1) == 3

    fun archivesForInstall(hasRootfs: Boolean): List<RuntimeArchive> =
        if (hasRootfs && !nativeEngine) archives.takeLast(1) else archives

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
            return fromJson(JSONObject(text)).also {
                if (it.nativeEngine != dsh.app.BuildConfig.NATIVE_ENGINE) throw RuntimeUpgradeBlocked("manifest")
            }
        }

        internal fun fromJson(json: JSONObject): RuntimeManifest {
            val schema = try { if (json.has("schema")) json.getInt("schema") else 1 }
                catch (_: Exception) { throw RuntimeUpgradeBlocked("manifest") }
            if (schema == 1 && json.has("layers")) throw RuntimeUpgradeBlocked("manifest")
            val archives = when (schema) {
                1 -> listOf(RuntimeArchive(json.getString("rootfs"), json.optLong("rootfsBytes", -1L),
                    json.optString("rootfsSha256").ifEmpty { null }, json.optLong("uncompressedBytes", -1L)))
                2 -> try {
                    require(!json.has("rootfs") && !json.has("rootfsSha256") && !json.has("rootfsFormat"))
                    val abi = json.getString("abi")
                    require(abi in listOf("arm64-v8a", "x86_64"))
                    val layers = json.getJSONObject("layers")
                    listOf("base", "engine").map { name ->
                        val layer = layers.getJSONObject(name)
                        val digest = layer.getString("sha256")
                        val tarDigest = layer.getString("tarSha256")
                        RuntimeArchive(layer.getString("asset"), layer.getLong("bytes"),
                            digest, layer.getLong("uncompressedBytes")).also {
                            require(it.bytes > 0 && it.uncompressedBytes >= 0 &&
                                layer.getLong("tarBytes") >= 0 &&
                                it.asset in listOf("$name-$abi.tar.xz", "$name-$abi.tar.gz") &&
                                listOf(digest, tarDigest).all { hash -> hash.matches(Regex("[0-9a-f]{64}")) })
                        }
                    }
                } catch (_: Exception) {
                    throw RuntimeUpgradeBlocked("manifest")
                }
                3 -> try {
                    require(!json.has("launch") && !json.has("rootfs") && !json.has("upgrade"))
                    require(json.getString("abi") in listOf("arm64-v8a", "x86_64"))
                    val layers = json.getJSONObject("layers")
                    require(layers.length() == 2)
                    listOf("deps", "dsh").map { name ->
                        val layer = layers.getJSONObject(name)
                        val digest = layer.getString("sha256")
                        require(layer.getString("asset") == "$name.tgz" && digest.matches(Regex("[a-f0-9]{64}")))
                        val rawBytes = layer.getLong("uncompressedBytes")
                        RuntimeArchive("$name.tgz", layer.getLong("bytes"), digest, rawBytes,
                            layer.optLong("installBytes", rawBytes)).also {
                            require(it.bytes > 0 && rawBytes > 0 && it.installBytes >= rawBytes)
                        }
                    }
                } catch (_: Exception) {
                    throw RuntimeUpgradeBlocked("manifest")
                }
                else -> throw RuntimeUpgradeBlocked("manifest")
            }
            val launch = json.optJSONObject("launch") ?: JSONObject()
            val argvJson = launch.optJSONArray("argv")
            val argv = if (argvJson != null) List(argvJson.length()) { argvJson.getString(it) } else emptyList()
            val envJson = launch.optJSONObject("env") ?: JSONObject()
            val env = envJson.keys().asSequence().associateWith { envJson.getString(it) }
            return RuntimeManifest(
                runtimeVersion = json.getString("runtimeVersion"),
                abi = json.optString("abi"),
                archives = archives,
                dshVersion = json.optString("dshVersion"),
                nodeVersion = json.optString("nodeVersion"),
                launchArgv = argv,
                launchEnv = env,
                raw = json,
            )
        }
    }
}
