package dsh.app.runtime

import dsh.app.files.FilesPlugin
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
        return JSONObject().put("schema", 3).put("runtimeVersion", "native-test-" + dsh.repeat(16)).put("abi", "arm64-v8a")
            .put("dshVersion", "test").put("nodeVersion", "test")
            .put("layers", JSONObject().put("deps", layer("deps", "a")).put("dsh", layer("dsh", dsh)))
    }

    @Test fun promptMemoryRequiresAnExactPatchMarker() {
        val json = manifest()
        fun supports() = RuntimeManifest.fromJson(json).hasPromptMemory
        assertFalse(supports())
        val patches = org.json.JSONArray().put("android-automatic-memory-context.diff.disabled")
        json.put("dshPatches", patches)
        assertFalse(supports())
        patches.put("android-automatic-memory-context.diff")
        assertTrue(supports())
    }

    @Test fun rejectsUnknownLayersAndGuestArguments() {
        val json = manifest()
        val native = RuntimeManifest.fromJson(json)
        assertEquals(listOf("deps.tgz", "dsh.tgz"), native.archives.map { it.asset })
        assertThrows(RuntimeUpgradeBlocked::class.java) { RuntimeManifest.fromJson(manifest().put("launch", JSONObject())) }
        json.getJSONObject("layers").getJSONObject("deps").put("asset", "../bad.tgz")
        assertThrows(RuntimeUpgradeBlocked::class.java) { RuntimeManifest.fromJson(json) }
    }

    @Test fun invalidMetadataCannotBeActivated() {
        val bad = listOf(
            manifest().put("abi", "armeabi-v7a"),
            manifest().put("runtimeVersion", "previous"),
            manifest().put("nodeVersion", ""),
            manifest().put("directEngine", JSONObject()),
            manifest().put("schema", 2),
            manifest().apply { getJSONObject("layers").put("extra", JSONObject()) },
        )
        for (json in bad) assertThrows(RuntimeUpgradeBlocked::class.java) { RuntimeManifest.fromJson(json) }
        for ((key, value) in listOf("bytes" to -1, "uncompressedBytes" to "1", "installBytes" to 1,
                "installBytes" to Long.MAX_VALUE, "bytes" to 1.1, "sha256" to "0")) {
            val json = manifest()
            json.getJSONObject("layers").getJSONObject("dsh").put(key, value)
            assertThrows(RuntimeUpgradeBlocked::class.java) { RuntimeManifest.fromJson(json) }
        }
    }

    @Test fun incompleteLayerIsRejectedBeforeTakingThePreviousRuntimeOffline() {
        val base = tmp.newFolder()
        val layers = NativeLayers(base)
        val archive = RuntimeManifest.fromJson(manifest()).archives.last()
        val version = base.write("rootfs.version", "previous")
        layers.staging(archive).write(NativeLaunch.ENTRY)
        assertThrows(IllegalStateException::class.java) { layers.requireStaged(archive) }
        assertEquals("previous", version.readText())
        assertFalse(base.resolve("previous-system.pending").exists())
    }

    private fun File.write(relative: String, text: String = "test") = resolve(relative).apply {
        parentFile!!.mkdirs()
        writeText(text)
    }

    private fun File.stageDependencies() {
        write("node_modules/node-addon-require-builtin/lib/index.js")
        write(NativeLaunch.TOOLS.removePrefix("opt/"))
        write("node_modules/@dsh-go/tools/python.json")
        write("node_modules/pnpm/bin/pnpm.mjs")
    }

    @Test fun officeIsRequiredOnlyInBuildsThatDeclareIt() {
        val json = manifest()
        val layers = NativeLayers(tmp.newFolder())
        val small = RuntimeManifest.fromJson(json).archives.last()
        val staging = layers.staging(small)
        staging.write(NativeLaunch.ENTRY)
        staging.write("android.patch.yml")
        layers.requireStaged(small)
        json.getJSONObject("layers").getJSONObject("dsh").put("officeKit", true)
        val full = RuntimeManifest.fromJson(json).archives.last()
        val kit = "node_modules/@deepseek-ai/libreoffice-kit"
        staging.write("$kit/lib/cli.js")
        staging.write("$kit/lib/index.js")
        staging.write("$kit-wasm/assets/dsoffice.wasm")
        assertThrows(IllegalStateException::class.java) { layers.requireStaged(full) }
        staging.write("$kit-wasm/assets/dsoffice.data")
        layers.requireStaged(full)
    }

    @Test fun incompleteToolsCannotReplaceWorkingDependencies() {
        val base = tmp.newFolder()
        val layers = NativeLayers(base)
        val deps = RuntimeManifest.fromJson(manifest()).archives.first()
        val ready = base.write("rootfs.version", "previous")
        layers.staging(deps).write("node_modules/node-addon-require-builtin/lib/index.js")
        assertThrows(IllegalStateException::class.java) { layers.activate(listOf(deps), "next", {}, {}) {} }
        assertEquals("previous", ready.readText())
    }

    @Test fun changingDshDoesNotTouchDependenciesOrHomeAndRetriesAfterInterruption() {
        val base = tmp.newFolder()
        val layers = NativeLayers(base)
        val original = RuntimeManifest.fromJson(manifest())
        val deps = original.archives.first()
        layers.staging(deps).stageDependencies()
        fun stage(archive: RuntimeArchive) {
            layers.staging(archive).write(NativeLaunch.ENTRY, archive.sha256)
            layers.staging(archive).write("android.patch.yml")
        }
        stage(original.archives.last())
        layers.activate(original.archives, "first", {}, {}) {}
        val saved = base.write("rootfs/root/workspace/notes", "user")
        val sentinel = base.write("rootfs/opt/node_modules/unchanged")
        val next = RuntimeManifest.fromJson(manifest("c"))
        val change = layers.forInstall(next, "first")
        assertEquals(listOf(next.archives.last()), change)
        stage(change.single())
        assertThrows(IllegalStateException::class.java) {
            layers.activate(change, "second", {}, {}) { error("interrupted") }
        }
        assertFalse(base.resolve("rootfs.version").exists())
        assertTrue(next.archives.all(layers::current))
        val retry = layers.forInstall(next, null)
        assertTrue(retry.isEmpty())
        layers.activate(retry, "second", {}, {}) {}
        assertEquals("second", base.resolve("rootfs.version").readText())
        assertEquals("user", saved.readText())
        assertTrue(sentinel.isFile)
        assertTrue(layers.current(deps))
        assertFalse(layers.current(original.archives.last()))
        assertEquals("c".repeat(64), base.resolve("rootfs/opt/dsh/" + NativeLaunch.ENTRY).readText())
    }

    @Test fun explicitRepairReplacesDamagedFilesEvenWithIntactLayerMarkers() {
        val base = tmp.newFolder()
        val layers = NativeLayers(base)
        val image = RuntimeManifest.fromJson(manifest())
        fun stage() {
            layers.staging(image.archives.first()).stageDependencies()
            layers.staging(image.archives.last()).apply {
                write(NativeLaunch.ENTRY)
                write("android.patch.yml")
                write("node_modules/@deepseek-ai/dsh-agent/lib/index.js", "original")
            }
        }
        stage()
        layers.activate(image.archives, image.runtimeVersion, {}, {}) {}
        val user = base.write("rootfs/root/workspace/notes", "saved")
        val agent = base.resolve("rootfs/opt/dsh/node_modules/@deepseek-ai/dsh-agent/lib/index.js")
        agent.writeText("damaged")
        assertTrue(image.archives.all(layers::current))
        val repair = layers.forInstall(image, image.runtimeVersion)
        assertEquals(image.archives, repair)
        stage()
        layers.activate(repair, image.runtimeVersion, {}, {}) {}
        assertEquals("original", agent.readText())
        assertEquals("saved", user.readText())
    }

    @Test fun completingAnInterruptedInstallNeedsNoArchiveReserve() {
        assertEquals(0L, requiredRuntimeInstallSpace(emptyList()))
    }

    @Test fun spaceCheckUsesTheSelectedLayersOnDiskEstimate() {
        val json = manifest()
        json.getJSONObject("layers").getJSONObject("dsh").put("installBytes", 10000)
        val archives = RuntimeManifest.fromJson(json).archives
        assertEquals(11500L, requiredRuntimeInstallSpace(archives.takeLast(1)))
        assertEquals(10083L * 115 / 100, requiredRuntimeInstallSpace(archives))
    }

    @Test fun nativeInstructionsOnlyDescribeAvailableStoragePaths() {
        val root = tmp.newFolder()
        val agents = root.resolve("root/.dsh/AGENTS.md")
        assertEquals(listOf("DSH-Android", "DSH-Go", "DSH"), FilesPlugin.OUTPUT_FOLDERS)
        for (locale in listOf("zh-CN", "en")) {
            fun instructions(enabled: Boolean): String {
                GuestSetup.writeAgentsMd(root, enabled, nativeLocale = locale)
                return agents.readText()
            }
            val granted = instructions(true)
            assertTrue(granted.contains(root.resolve("root/workspace").absolutePath))
            assertTrue(granted.contains("/sdcard/Download/${FilesPlugin.OUTPUT_FOLDERS.first()}/"))
            assertFalse(granted.contains("/sdcard/Download/DSH-Go/"))
            assertFalse(granted.contains("/root/手机存储"))
            assertFalse(instructions(false).contains("/sdcard/Download/DSH-Android/"))
        }
    }

    @Test fun nativeLinkerFailureIsDistinctFromLowMemoryAndUnrelatedChildOutput() {
        val diagnostic = """CANNOT LINK EXECUTABLE "/data/app/test/lib/arm64/libdshnode.so": missing library"""
        fun classify(ready: Long?, tail: String) = CrashClassifier.classify(1, ready, 10, 1, listOf(tail), false)
        assertEquals(FailureKind.LAUNCH_FAILED, classify(null, diagnostic).kind)
        assertEquals(FailureKind.KILLED, classify(null, diagnostic.replace("libdshnode", "other")).kind)
        assertEquals(FailureKind.KILLED, classify(5, diagnostic).kind)
    }

    @Test fun nativeSegfaultDoesNotLookLikeAnExternalKill() {
        fun failure(ready: Long?, code: Int = 139) =
            CrashClassifier.classify(code, ready, 250_000, 0, emptyList(), false)
        assertEquals(FailureKind.STARTUP_FAILED, failure(null).kind)
        val early = failure(249_000)
        assertEquals(FailureKind.CRASHED_EARLY, early.kind)
        assertTrue(early.summary.orEmpty().contains("SIGSEGV"))
        val late = failure(1)
        assertEquals(FailureKind.CRASHED_LATE, late.kind)
        assertNull(SafePolicy.autoRestartDelay(late.kind, 139, 249_999, emptyList(), 250_000))
        assertEquals(FailureKind.KILLED, failure(1, 137).kind)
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
        assertEquals(base.resolve(NativeLaunch.TOOLS).toURI().toASCIIString(), normal.command()[3])
        assertEquals(listOf("--host", "127.0.0.1", "--port", "9876", "--no-open"), normal.command().takeLast(5))
        val safe = plan(true)
        assertEquals(base.path + SafeMode.HOME, safe.environment()["DSH_HOME"])
        assertFalse(safe.command().contains(base.path + PhoneGuest.PATCH))
        assertFalse(safe.command().contains(base.path + AppAuthGuest.PATCH))
        assertTrue(safe.command().contains(base.path + SafeMode.OVERLAY))
        assertFalse(safe.command().contains("--import"))
        for (p in listOf(normal, safe)) {
            assertEquals(base.path + RuntimePrivacyGuest.PATCH, p.command().dropLast(5).last())
            assertEquals(base.canonicalPath, p.environment()["DSH_GO_RUNTIME_ROOT"])
            assertFalse(p.environment().containsKey("PROOT_TMP_DIR"))
        }
    }
}
