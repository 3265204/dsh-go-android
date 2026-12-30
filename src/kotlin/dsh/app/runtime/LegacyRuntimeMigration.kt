package dsh.app.runtime

import java.io.File
import java.nio.file.Files
import java.nio.file.LinkOption.NOFOLLOW_LINKS
import java.nio.file.StandardCopyOption.ATOMIC_MOVE

/**
 * One-way import of a pre-Node installation. The physical home stays in place so that existing
 * workspace paths and document IDs keep working. Other system files may contain user edits.
 * Park them outside the active runtime, never use them as an engine or overwrite a previous copy.
 */
internal class LegacyRuntimeMigration(private val base: File, private val sync: () -> Unit) {
    private val root = File(base, "rootfs")
    private val pending = File(base, "previous-system.pending")
    private val saved = File(base, "previous-system")
    private val carry = File(base, "home.carry")
    private val home = File(root, "root")
    private val version = File(base, "rootfs.version")

    private fun File.present() = Files.exists(toPath(), NOFOLLOW_LINKS)

    private fun checkDirectory(dir: File) {
        if (dir.present() && (!Files.isDirectory(dir.toPath(), NOFOLLOW_LINKS) || dir.canonicalFile != dir.absoluteFile)) {
            throw RuntimeUpgradeBlocked("layout")
        }
    }

    private fun move(source: File, destination: File) {
        if (destination.present()) throw RuntimeUpgradeBlocked("legacy_interrupted")
        Files.move(source.toPath(), destination.toPath(), ATOMIC_MOVE)
    }

    fun hasBackup(): Boolean =
        !pending.present() && Files.isDirectory(saved.toPath(), NOFOLLOW_LINKS) && saved.canonicalFile == saved.absoluteFile

    /** Only the explicit cleanup action may discard the parked files. An interruption leaves
     * the remainder visible for a retry, with no changes to either active home. */
    fun discardBackup() {
        check(!pending.present() && version.isFile && version.readText().trim().startsWith("native-"))
        if (!saved.present()) return
        check(hasBackup()) { "old runtime backup unavailable" }
        saved.deleteRecursivelySafely()
        check(!saved.present()) { "old runtime backup cleanup incomplete" }
        sync()
    }

    // Import parks the old opt directory, including any matching layer stamps left there.
    fun needsImport(): Boolean {
        if (pending.present()) return true
        val marker = version.takeIf { it.isFile }?.readText()?.trim()
        if (!marker.isNullOrEmpty()) return !marker.startsWith("native-")
        return carry.present() || File(root, "etc/dsh-app/runtime.json").isFile ||
            File(root, "opt/node").present() || File(base, "engine.upgrade").present() ||
            File(base, "rootfs.old").present() || File(base, "tawcroot").present() ||
            File(home, ".l2s").present()
    }

    /** Called after verifying the incoming layers, with the service stopped and SAF writes suspended. */
    fun run() {
        checkDirectory(root)
        checkDirectory(home)
        checkDirectory(carry)
        checkDirectory(pending)
        if (!needsImport()) return
        val resuming = pending.present()
        if (saved.present()) throw RuntimeUpgradeBlocked("legacy_interrupted")
        if (!home.present() && !carry.present() && File(base, "rootfs.old/root").present()) {
            throw RuntimeUpgradeBlocked("legacy_interrupted")
        }
        check(root.isDirectory || root.mkdirs())
        if (!resuming) {
            check(pending.mkdir())
            sync()
        }
        // An interrupted old swap has the original home in home.carry. Preserve any replacement
        // skeleton as well. The marker directory is created only after all links are materialized.
        val system = File(pending, "system")
        checkDirectory(system)
        val rescue = SafeMode.HOME.removePrefix("/")
        if (!system.present()) {
            if (carry.present()) {
                if (home.present()) move(home, File(pending, "replacement-home"))
                move(carry, home)
            }
            val rescueHome = File(root, rescue)
            checkDirectory(rescueHome)
            LegacyFileLinks(root, sync).materialize(listOf(home, rescueHome))
            sync()
            check(system.mkdir())
            sync()
        }
        Files.deleteIfExists(version.toPath())
        val pool = File(home, ".l2s")
        if (pool.present()) move(pool, File(pending, "link-pool"))
        val shortcut = File(home, "手机存储")
        if (Files.isSymbolicLink(shortcut.toPath()) && Files.readSymbolicLink(shortcut.toPath()).toString() == "/sdcard") {
            move(shortcut, File(pending, "storage-shortcut"))
        }
        // Each rename itself records progress. Installation of the new JS layers only starts
        // after the last rename, so retries cannot mistake them for old system files.
        for (entry in checkNotNull(root.listFiles())) {
            // Recovery may already have recreated var to hold the imported rescue home.
            if (entry == home || (entry.name == "var" && File(system, "var").present())) continue
            move(entry, File(system, entry.name))
        }
        for (name in listOf("engine.prepare", "engine.upgrade", "engine.done", "rootfs.old", "tawcroot")) {
            val old = File(base, name)
            if (old.present()) move(old, File(pending, name))
        }
        // Rescue conversations have a separate data directory outside the user's normal home.
        val original = File(system, rescue)
        if (original.present()) {
            checkDirectory(original)
            val dest = File(root, rescue)
            check(dest.parentFile!!.mkdirs() || dest.parentFile!!.isDirectory)
            move(original, dest)
        }
        sync()
        move(pending, saved)
        sync()
    }
}
