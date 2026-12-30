package dsh.app.runtime

import java.io.File
import java.io.IOException
import java.nio.file.Files
import java.nio.file.Paths
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class LegacyRuntimeMigrationTest {
    @get:Rule val tmp = TemporaryFolder()

    private fun File.write(path: String, content: String = path) = resolve(path).apply {
        parentFile!!.mkdirs()
        writeText(content)
    }

    private fun File.link(path: String, target: String) {
        val file = resolve(path)
        file.parentFile!!.mkdirs()
        Files.createSymbolicLink(file.toPath(), Paths.get(target))
    }

    private fun old() = tmp.newFolder().apply {
        write("rootfs.version", "r20-old")
        write("rootfs/etc/dsh-app/runtime.json")
        write("rootfs/usr/local/tool", "custom")
        write("rootfs/opt/node/bin/node", "old")
        write("rootfs/root/workspace/工作.txt", "kept")
        write("rootfs/root/.dsh/sessions/chat", "contents")
        write("rootfs/var/lib/dsh-app/safe-mode/home/recovery", "safe")
        write("rootfs/root/.l2s/.l2s.name0001.0002", "linked")
        link("rootfs/root/.l2s/.l2s.name0001", "/root/.l2s/.l2s.name0001.0002")
        link("rootfs/root/workspace/from-pool", "/root/.l2s/.l2s.name0001")
        link("rootfs/root/workspace/relative-pool", "../.l2s/.l2s.name0001")
        link("rootfs/root/workspace/shortcut", "/root/workspace/工作.txt")
        link("rootfs/root/手机存储", "/sdcard")
        write("tawcroot/link/123-4", "old token")
        link("rootfs/root/workspace/from-store", "tawcroot:link:123-4")
        write("engine.upgrade/old/engine", "interrupted")
    }

    @Test fun unmarkedInstallationWithOnlyAnOldPoolIsImportedOnce() {
        val base = tmp.newFolder()
        val migration = LegacyRuntimeMigration(base) {}
        assertFalse(migration.needsImport())
        base.write("rootfs/root/.l2s/object", "preserved")
        base.link("rootfs/root/workspace/alias", "../.l2s/object")
        assertTrue(migration.needsImport())
        migration.run()
        assertEquals("preserved", base.resolve("rootfs/root/workspace/alias").readText())
        assertFalse(migration.needsImport())
        base.write("rootfs.version", "native-current")
        assertFalse(migration.needsImport())
        base.resolve("previous-system.pending").mkdir()
        assertTrue(migration.needsImport())
    }

    @Test fun explicitCleanupRequiresCompletedActivationAndLeavesCurrentDataInPlace() {
        val base = old()
        val migration = LegacyRuntimeMigration(base) {}
        assertFalse(migration.hasBackup())
        migration.run()
        assertTrue(migration.hasBackup())
        assertThrows(IllegalStateException::class.java) { migration.discardBackup() }
        base.write("rootfs.version", "native-next")
        val workspace = base.resolve("rootfs/root/workspace")
        base.link("previous-system/system/link-to-active", workspace.absolutePath)
        migration.discardBackup()
        migration.discardBackup()
        assertFalse(migration.hasBackup())
        assertFalse(base.resolve("previous-system").exists())
        assertEquals("kept", workspace.resolve("工作.txt").readText())
        assertEquals("linked", workspace.resolve("from-pool").readText())
        assertEquals("contents", base.resolve("rootfs/root/.dsh/sessions/chat").readText())
        assertEquals("safe", base.resolve("rootfs/var/lib/dsh-app/safe-mode/home/recovery").readText())
    }

    @Test fun cleanupDoesNotTouchAnIncompleteMigration() {
        val base = old()
        base.write("previous-system.pending/system/usr/local/custom", "waiting")
        base.write("previous-system/system/usr/local/old", "saved")
        base.write("rootfs.version", "native-other")
        val migration = LegacyRuntimeMigration(base) {}
        assertFalse(migration.hasBackup())
        assertThrows(IllegalStateException::class.java) { migration.discardBackup() }
        assertEquals("saved", base.resolve("previous-system/system/usr/local/old").readText())
        assertEquals("waiting", base.resolve("previous-system.pending/system/usr/local/custom").readText())
    }

    private fun verify(base: File) {
        val active = base.resolve("rootfs")
        assertEquals("kept", active.resolve("root/workspace/工作.txt").readText())
        assertEquals("kept", active.resolve("root/workspace/shortcut").readText())
        assertEquals("contents", active.resolve("root/.dsh/sessions/chat").readText())
        assertEquals("safe", active.resolve("var/lib/dsh-app/safe-mode/home/recovery").readText())
        assertEquals("old token", active.resolve("root/workspace/from-store").readText())
        for (name in listOf("from-pool", "relative-pool")) {
            val file = active.resolve("root/workspace/$name")
            assertFalse(Files.isSymbolicLink(file.toPath()))
            assertEquals("linked", file.readText())
        }
        assertFalse(Files.isSymbolicLink(active.resolve("root/手机存储").toPath()))
        assertFalse(active.resolve("root/.l2s").exists())
        assertFalse(active.resolve("opt/node").exists())
        assertFalse(active.resolve("usr").exists())
        assertFalse(base.resolve("rootfs.version").exists())
        assertFalse(base.resolve("previous-system.pending").exists())
        assertEquals("custom", base.resolve("previous-system/system/usr/local/tool").readText())
        assertEquals("interrupted", base.resolve("previous-system/engine.upgrade/old/engine").readText())
    }

    @Test fun resumesAfterEveryDurabilityBarrierWithoutReplacingUserData() {
        var barriers = 0
        val reference = old()
        LegacyRuntimeMigration(reference) { barriers++ }.run()
        verify(reference)
        assertTrue(barriers > 2)
        for (failAt in 1..barriers) {
            val base = old()
            var n = 0
            assertThrows(IOException::class.java) {
                LegacyRuntimeMigration(base) { if (++n == failAt) throw IOException("interrupted") }.run()
            }
            repeat(2) { LegacyRuntimeMigration(base) {}.run() }
            verify(base)
            base.write("rootfs.version", "native-next")
            base.write("rootfs/usr/my-file", "leave alone")
            LegacyRuntimeMigration(base) {}.run()
            assertEquals("leave alone", base.resolve("rootfs/usr/my-file").readText())
        }
    }

    @Test fun missingOrDamagedStoreBlocksMigrationAndRetryPreservesTheData() {
        for (store in listOf("tawcroot/link/123-4", "rootfs/root/.l2s/.l2s.name0001.0002")) {
            val base = old()
            val file = base.resolve(store)
            val body = file.readText()
            check(file.delete())
            val error = assertThrows(RuntimeUpgradeBlocked::class.java) { LegacyRuntimeMigration(base) {}.run() }
            assertEquals("runtime_upgrade_blocked:legacy_links", error.message)
            assertTrue(base.resolve("rootfs/usr/local/tool").isFile)
            assertFalse(base.resolve("previous-system").exists())
            file.writeText(body)
            LegacyRuntimeMigration(base) {}.run()
            verify(base)
        }
    }

    @Test fun resumesWithCarriedHomeAndPreservesTheReplacementTree() {
        val base = old()
        check(base.resolve("rootfs/root").renameTo(base.resolve("home.carry")))
        base.write("rootfs/root/.profile", "replacement")
        LegacyRuntimeMigration(base) {}.run()
        verify(base)
        assertEquals("replacement", base.resolve("previous-system/replacement-home/.profile").readText())
    }

    @Test fun emptyAndNativeTreesAreNeverTreatedAsOldSystems() {
        val base = tmp.newFolder()
        LegacyRuntimeMigration(base) {}.run()
        assertTrue(base.list()!!.isEmpty())
        base.write("rootfs.version", "native-only")
        base.write("rootfs/usr/mine", "local")
        LegacyRuntimeMigration(base) {}.run()
        assertEquals("local", base.resolve("rootfs/usr/mine").readText())
        assertFalse(base.resolve("previous-system").exists())
    }

    @Test fun aUserNamedStorageShortcutAndExistingBackupAreNotOverwritten() {
        val base = old()
        check(base.resolve("rootfs/root/手机存储").delete())
        base.write("rootfs/root/手机存储", "mine")
        base.write("previous-system/canary", "saved")
        assertThrows(RuntimeUpgradeBlocked::class.java) { LegacyRuntimeMigration(base) {}.run() }
        assertEquals("saved", base.resolve("previous-system/canary").readText())
        assertEquals("mine", base.resolve("rootfs/root/手机存储").readText())
    }

    @Test fun tooLittleSpaceNeverPublishesPartialFiles() {
        val base = old()
        val root = base.resolve("rootfs")
        val err = assertThrows(RuntimeUpgradeBlocked::class.java) {
            LegacyFileLinks(root, {}, freeBytes = { 1L }).materialize(listOf(root.resolve("root")))
        }
        assertEquals("runtime_upgrade_blocked:space", err.message)
        assertTrue(Files.isSymbolicLink(root.resolve("root/workspace/from-store").toPath()))
        assertTrue(Files.isSymbolicLink(root.resolve("root/workspace/from-pool").toPath()))
        assertEquals("old token", base.resolve("tawcroot/link/123-4").readText())
    }

    @Test fun interruptedResetRestoresTokenBackedSkillsFromRetiredStore() {
        val parent = tmp.newFolder()
        val base = parent.resolve("runtime")
        val retired = parent.resolve("runtime.reset")
        val keep = parent.resolve("runtime-keep")
        val path = "root/.dsh/skills"
        retired.write("reset.keep", path)
        retired.link("rootfs/$path/token", "tawcroot:link:123-4")
        retired.write("tawcroot/link/456-7", "other token")
        assertThrows(KeepFailed::class.java) { settleReset(base, retired, keep, sync = {}) }
        assertTrue(retired.resolve("reset.keep").isFile)
        assertTrue(Files.isSymbolicLink(retired.resolve("rootfs/$path/token").toPath()))
        retired.write("tawcroot/link/123-4", "token skill")
        settleReset(base, retired, keep, sync = {})
        assertFalse(retired.exists())
        restoreKept(keep, base.resolve("rootfs"))
        assertEquals("token skill", base.resolve("rootfs/$path/token").readText())
    }

    @Test fun interruptedResetFindsPoolInCarriedHomeEvenWithoutCurrentRoot() {
        val parent = tmp.newFolder()
        val base = parent.resolve("runtime")
        val retired = parent.resolve("runtime.reset")
        val keep = parent.resolve("runtime-keep")
        val path = "root/.agents/skills"
        retired.write("reset.keep", path)
        retired.write("home.carry/.l2s/entry", "pool skill")
        retired.link("home.carry/.agents/skills/link", "/root/.l2s/entry")
        settleReset(base, retired, keep, sync = {})
        restoreKept(keep, base.resolve("rootfs"))
        assertEquals("pool skill", base.resolve("rootfs/$path/link").readText())
    }
}
