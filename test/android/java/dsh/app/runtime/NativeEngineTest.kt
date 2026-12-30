package dsh.app.runtime

import dsh.app.phone.PhoneGuest
import java.io.File
import java.nio.file.Files
import org.json.JSONObject
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class NativeEngineTest {
    @get:Rule val tmp = TemporaryFolder()

    private fun manifest(dsh: String = "b"): JSONObject {
        fun layer(name: String, digit: String) = JSONObject().put("asset", "$name.tgz")
            .put("sha256", digit.repeat(64)).put("bytes", 51).put("uncompressedBytes", 83)
        return JSONObject().put("schema", 3).put("runtimeVersion", "native-$dsh").put("abi", "x86_64")
            .put("layers", JSONObject().put("deps", layer("deps", "a")).put("dsh", layer("dsh", dsh)))
    }

    @Test fun rejectsUnknownLayersAndGuestArguments() {
        val json = manifest()
        val native = RuntimeManifest.fromJson(json)
        assertTrue(native.nativeEngine)
        assertEquals(listOf("deps.tgz", "dsh.tgz"), native.archivesForInstall(true).map { it.asset })
        assertThrows(RuntimeUpgradeBlocked::class.java) { RuntimeManifest.fromJson(manifest().put("launch", JSONObject())) }
        json.getJSONObject("layers").getJSONObject("deps").put("asset", "../bad.tgz")
        assertThrows(RuntimeUpgradeBlocked::class.java) { RuntimeManifest.fromJson(json) }
    }

    private fun File.write(relative: String, text: String = "test") = resolve(relative).apply {
        parentFile!!.mkdirs()
        writeText(text)
    }

    @Test fun changingDshDoesNotTouchDependenciesOrHomeAndRetriesAfterInterruption() {
        val base = tmp.newFolder()
        val layers = NativeLayers(base)
        val original = RuntimeManifest.fromJson(manifest())
        val deps = original.archives.first()
        layers.staging(deps).write("node_modules/node-addon-require-builtin/lib/index.js")
        fun stage(archive: RuntimeArchive) {
            layers.staging(archive).write(NativeLaunch.ENTRY, archive.sha256!!)
            layers.staging(archive).write("android.patch.yml")
        }
        stage(original.archives.last())
        layers.activate(original.archives, "first", {}, {}) {}
        val saved = base.write("rootfs/root/workspace/notes", "user")
        val sentinel = base.write("rootfs/opt/node_modules/unchanged")
        val next = RuntimeManifest.fromJson(manifest("c"))
        val change = next.archives.filterNot(layers::current)
        assertEquals(listOf(next.archives.last()), change)
        stage(change.single())
        assertThrows(IllegalStateException::class.java) {
            layers.activate(change, "second", {}, {}) { error("interrupted") }
        }
        assertFalse(base.resolve("rootfs.version").exists())
        assertTrue(next.archives.all(layers::current))
        layers.activate(emptyList(), "second", {}, {}) {}
        assertEquals("second", base.resolve("rootfs.version").readText())
        assertEquals("user", saved.readText())
        assertTrue(sentinel.isFile)
        assertTrue(layers.current(deps))
        assertFalse(layers.current(original.archives.last()))
        assertEquals("c".repeat(64), base.resolve("rootfs/opt/dsh/" + NativeLaunch.ENTRY).readText())
    }

    @Test fun installationRefusesSymlinkParent() {
        val base = tmp.newFolder()
        Files.createSymbolicLink(base.resolve("rootfs").toPath(), tmp.newFolder().toPath())
        assertThrows(IllegalStateException::class.java) {
            NativeLayers(base).activate(emptyList(), "bad", {}, {}) {}
        }
    }

    @Test fun launchUsesOnlyPrivatePathsAndKeepsPrivacyInSafeMode() {
        val base = tmp.newFolder("with spaces")
        val libs = tmp.newFolder()
        libs.write("libdshnode.so").setExecutable(true)
        for (path in listOf(PhoneGuest.PATCH, AppAuthGuest.PATCH, SessionSearchGuest.PATCH, SafeMode.OVERLAY,
                            RuntimePrivacyGuest.PATCH, "/opt/dsh/android.patch.yml")) {
            base.write(path.removePrefix("/"))
        }
        fun plan(safe: Boolean) = NativeLaunch.prepare(base, libs, 9876, mapOf("HOME" to "/wrong"),
            safe, phone = true, search = true, auth = true)
        val normal = plan(false)
        assertEquals(libs.resolve("libdshnode.so").path, normal.command().first())
        assertEquals(base.resolve("root/workspace"), normal.directory())
        assertEquals(base.resolve("root/.dsh").path, normal.environment()["DSH_HOME"])
        assertTrue(normal.command().contains(base.path + PhoneGuest.PATCH))
        assertEquals(listOf("--host", "127.0.0.1", "--port", "9876", "--no-open"), normal.command().takeLast(5))
        val safe = plan(true)
        assertEquals(base.path + SafeMode.HOME, safe.environment()["DSH_HOME"])
        assertFalse(safe.command().contains(base.path + PhoneGuest.PATCH))
        assertFalse(safe.command().contains(base.path + AppAuthGuest.PATCH))
        assertTrue(safe.command().contains(base.path + SafeMode.OVERLAY))
        for (p in listOf(normal, safe)) {
            assertEquals(base.path + RuntimePrivacyGuest.PATCH, p.command().dropLast(5).last())
            assertEquals(base.canonicalPath, p.environment()["DSH_GO_RUNTIME_ROOT"])
            assertFalse(p.environment().containsKey("PROOT_TMP_DIR"))
        }
    }
}
