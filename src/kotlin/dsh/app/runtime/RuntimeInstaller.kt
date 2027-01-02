package dsh.app.runtime

import dsh.app.i18n.AppStrings
import dsh.app.R
import android.content.Context
import android.content.res.AssetManager
import java.io.File
import java.nio.channels.FileChannel
import java.nio.file.Files
import java.nio.file.StandardOpenOption
import java.security.DigestInputStream
import java.security.MessageDigest
import java.io.FileOutputStream
import java.nio.file.StandardCopyOption.ATOMIC_MOVE
import java.nio.file.StandardCopyOption.REPLACE_EXISTING

// Android may alias /data/user/0 to /data/data in the app's mount namespace.
// Resolve only the framework directory so guards still see links inside it.
internal fun runtimeBaseDir(filesDir: File): File = File(filesDir.canonicalFile, "runtime")

/**
 * Installs the two JS layers in app-private storage. Keep rootfs/root as the permanent data
 * path so upgrades preserve sessions, workspace files and the published document IDs.
 */
class RuntimeInstaller(
    private val context: Context,
    private val manifest: RuntimeManifest,
    private val onLog: (String) -> Unit,
    private val sync: () -> Unit = ::syncFilesystems,
) {
    val baseDir = runtimeBaseDir(context.filesDir)
    val rootfs = File(baseDir, "rootfs")
    private val versionFile = File(baseDir, "rootfs.version")
    private val staging = File(baseDir, "staging")
    private val retiredDir = File(baseDir.parentFile, "runtime.reset")
    private val keepDir = File(baseDir.parentFile, "runtime-keep")

    private val native = NativeLayers(baseDir)
    internal val legacy = LegacyRuntimeMigration(baseDir, sync)

    fun installedVersion(): String? =
        if (rootfs.isDirectory && versionFile.isFile) versionFile.readText().trim().ifEmpty { null } else null

    fun isCurrent(): Boolean =
        installedVersion() == manifest.runtimeVersion && !legacy.needsImport() && manifest.archives.all(native::current)

    /**
     * Extracts changed JS layers; [onProgress] gets (compressedBytesRead, totalCompressedBytes).
     * Fails with [KeepFailed] when what a reset kept cannot go back; [dropKept] then gives up
     * whatever cannot and installs anyway.
     */
    fun install(dropKept: Boolean = false, onProgress: (Long, Long) -> Unit) {
        if (baseDir.canonicalFile != baseDir.absoluteFile) throw RuntimeUpgradeBlocked("layout")
        // A reset killed halfway finishes first, so what it keeps is in runtime-keep for the restore.
        settleReset(baseDir, retiredDir, keepDir, dropKept, sync)
        baseDir.mkdirs()
        // A killed picker import can leave a partial copy when setup resumes without a retry.
        LegacyHomeImport.pending(baseDir).deleteRecursivelySafely()
        staging.deleteRecursivelySafely()
        val archives = if (legacy.needsImport()) manifest.archives else native.forInstall(manifest, installedVersion())
        checkFreeSpace(archives)
        check(staging.mkdir()) { "cannot prepare native layers" }
        val total = archives.sumOf { it.bytes }
        onLog("[dsh-app] install assets: ${archives.joinToString { it.asset }} ($total compressed bytes)")
        var completed = 0L
        var lastReported = 0L
        for (archive in archives) {
            val assetPath = "${RuntimeManifest.ASSET_DIR}/${archive.asset}"
            val progress: (Long) -> Unit = { read ->
                val aggregate = completed + read
                if (aggregate - lastReported >= 512 * 1024 || aggregate == total) {
                    lastReported = aggregate
                    onProgress(aggregate, total)
                }
            }
            timed("verify") {
                val digest = MessageDigest.getInstance("SHA-256")
                DigestInputStream(context.assets.open(assetPath, AssetManager.ACCESS_STREAMING), digest).use { input ->
                    val buffer = ByteArray(1 shl 16)
                    while (input.read(buffer) >= 0) {}
                }
                if (digest.digest().joinToString("") { "%02x".format(it) } != archive.sha256) {
                    staging.deleteRecursivelySafely()
                    throw IllegalStateException(AppStrings.get(context, R.string.service_package_checksum_failed))
                }
            }
            timed("extract") {
                val target = native.staging(archive)
                check(target.mkdir()) { "stage_create_failed" }
                context.assets.open(assetPath, AssetManager.ACCESS_STREAMING).use { raw ->
                    TarExtractor(target, progress).extract(raw, archive.uncompressedBytes)
                }
            }
            native.requireStaged(archive)
            completed += archive.bytes
        }
        onProgress(total, total)
        timed("activate") {
            legacy.run()
            native.activate(archives, manifest.runtimeVersion, sync = sync) {
                restoreKept(keepDir, rootfs, dropKept)
            }
        }
    }

    private inline fun <T> timed(phase: String, block: () -> T): T {
        val started = System.nanoTime()
        try {
            return block()
        } finally {
            onLog("[dsh-app] install $phase: ${(System.nanoTime() - started) / 1_000_000} ms")
        }
    }

    private fun checkFreeSpace(archives: List<RuntimeArchive>) {
        val need = requiredRuntimeInstallSpace(archives)
        val free = context.filesDir.usableSpace
        if (free < need) {
            val mb = { b: Long -> b / (1024 * 1024) }
            throw IllegalStateException(AppStrings.get(context, R.string.service_storage_insufficient, mb(need), mb(free)))
        }
    }

    /** Deletes the runtime; [keep] (paths under the rootfs) waits in runtime-keep for the next install. */
    fun reset(keep: List<String>) {
        if (keep.isNotEmpty() && File(baseDir, "tawcroot").present()) {
            val home = File(baseDir, "home.carry").takeIf { it.isDirectory } ?: File(rootfs, "root")
            LegacyFileLinks(rootfs, sync, home).materialize(keep.map { File(home, it.removePrefix("root/")) })
        }
        retireRuntime(baseDir, retiredDir, keepDir, keep, sync)
    }

}

internal fun requiredRuntimeInstallSpace(archives: List<RuntimeArchive>): Long =
    archives.sumOf { it.installBytes } * 115 / 100

/** Recursive delete that removes symlinks without following them and copes with read-only dirs. */
internal fun File.deleteRecursivelySafely() {
    if (isSymlink()) {
        delete()
        return
    }
    if (isDirectory) {
        if (!canWrite()) runCatching { android.system.Os.chmod(path, 0x1C0) } // 0700
        if (!canWrite()) setWritable(true) // no android.system off the device (JVM tests)
        listFiles()?.forEach { it.deleteRecursivelySafely() }
    }
    delete()
}

private fun File.isSymlink(): Boolean = try {
    android.system.OsConstants.S_ISLNK(android.system.Os.lstat(path).st_mode)
} catch (_: Exception) {
    // No android.system off the device (JVM tests).
    runCatching { Files.isSymbolicLink(toPath()) }.getOrDefault(false)
}

/** Exists, counting a symlink whose target is gone. */
private fun File.present(): Boolean = exists() || isSymlink()

internal fun syncDirectory(directory: File) {
    FileChannel.open(directory.toPath(), StandardOpenOption.READ).use { it.force(true) }
}

/** What 「重置运行环境」 can keep of the user's /root (paths under the rootfs). */
enum class ResetKeep(val wire: String, val paths: List<String>) {
    /** `$DSH_HOME/dsh-go` (ui.json) and both user skill roots: small, written by the user, harmless. */
    UI_AND_SKILLS("uiAndSkills", listOf("root/.dsh/dsh-go", "root/.dsh/skills", "root/.agents/skills")),

    /** Installed plugins with their settings, the global settings layer and the home `.env`. */
    PLUGINS_AND_SETTINGS("pluginsAndSettings", listOf("root/.dsh/profiles", "root/.dsh/cordis.patch.yml", "root/.dsh/.env"));

    companion object {
        /** Every path a reset can keep; none lies inside another. */
        val ALL: List<String> = entries.flatMap { it.paths }

        fun fromWire(names: Collection<String>): Set<ResetKeep> = entries.filterTo(LinkedHashSet()) { it.wire in names }
    }
}

/** Native skill edits follow the kept projection until restore moves it back into rootfs. */
internal fun phoneSkillRoot(base: File, sync: () -> Unit = ::syncFilesystems): File {
    val keep = File(base.parentFile, "runtime-keep")
    settleReset(base, File(base.parentFile, "runtime.reset"), keep, sync = sync)
    val rootfs = File(base, "rootfs")
    // An interrupted upgrade may still own the original home until installation resumes.
    if (File(base, "rootfs.version").present() || File(base, "previous-system.pending").present() ||
        File(base, "engine.upgrade").present() ||
        File(base, "home.carry").present() || File(base, "rootfs.old").present() || rootfs.isSymlink()) return rootfs
    return if (File(keep, "root/.dsh/skills").present()) keep else rootfs
}

/** The reset's choice of paths, written into the runtime before it is retired. */
private const val KEEP_LIST = "reset.keep"

/**
 * What a reset kept could not be moved; nothing is lost, and the install can be retried or told
 * to drop what cannot move. The message starts with `keep:` (the app's failure page looks for it).
 */
class KeepFailed(rel: String) : IllegalStateException("keep: could not move $rel")

/**
 * Deletes [base] but keeps [paths] of its rootfs in [keep]. The runtime is first renamed to [retired]
 * in one step, so from then on it reads as not installed, and the list of paths goes with it: a reset
 * killed at any point is finished by the next one or by the next install ([settleReset]). Nothing is
 * deleted before what is kept has moved.
 */
internal fun retireRuntime(base: File, retired: File, keep: File, paths: List<String>, sync: () -> Unit = ::syncFilesystems) {
    settleReset(base, retired, keep, sync = sync)
    // A second reset can change an earlier keep before the next installation.
    // Publish that choice before deleting either kept files or private skills.
    if (!base.exists()) check(base.mkdirs()) { "could not prepare the runtime reset" }
    val list = File(base, KEEP_LIST)
    list.writeText(paths.joinToString("\n"))
    if (!base.renameTo(retired)) {
        list.delete()
        throw IllegalStateException("could not retire the runtime")
    }
    settleReset(base, retired, keep, sync = sync)
}

/**
 * Finishes a retired runtime: moves its listed paths into [keep], then deletes it. A path that
 * [keep] already holds is an earlier reset's, not restored yet (the runtime never got installed),
 * so that copy is the user's and the retired one is a fresh one. If a move fails, the retired
 * runtime stays as it is and the next attempt picks up from there; with [dropFailed] it is deleted
 * with whatever could not move.
 */
internal fun settleReset(base: File, retired: File, keep: File, dropFailed: Boolean = false, sync: () -> Unit = ::syncFilesystems) {
    if (!retired.present()) return
    val list = File(retired, KEEP_LIST)
    val listed = readKeepList(list)
    // An interrupted pre-Node upgrade may still have the authoritative home here.
    // A reset during that interrupted upgrade must not keep the fresh rootfs skeleton.
    val carry = File(retired, "home.carry")
    val home = if (carry.exists()) carry else File(retired, "rootfs/root")
    for (rel in listed.orEmpty()) {
        val from = File(home, rel.removePrefix("root/"))
        val to = File(keep, rel)
        if (!from.present() || to.present()) continue
        // An interrupted reset can still reference the original home by its pre-retirement path.
        try {
            val store = File(retired, "tawcroot")
            if (File(home, ".l2s").present() || store.present()) {
                LegacyFileLinks(File(base, "rootfs"), sync, home, legacyStore = store)
                    .materialize(listOf(from), recoverJournal = false)
            }
        } catch (_: Exception) {
            if (!dropFailed) throw KeepFailed(rel)
            // Still move this item: a failed conversion must not discard its ordinary files.
        }
        to.parentFile?.mkdirs()
        if (!from.renameTo(to) && !dropFailed) throw KeepFailed(rel)
    }
    // An unreadable list keeps whatever is already kept.
    if (listed != null) {
        pruneKept(keep, listed)
        prunePhoneSkills(base, listed)
    }
    // The list goes first: a delete cut short leaves nothing that a later settle would keep.
    list.delete()
    retired.deleteRecursivelySafely()
}

/** The private authority lives beside runtime; consume the same reset journal before deleting it. */
private fun prunePhoneSkills(base: File, paths: List<String>) {
    if (ResetKeep.UI_AND_SKILLS.paths.all { it in paths }) return
    val records = File(base.parentFile, "phone-skills")
    records.deleteRecursivelySafely()
    check(!records.present()) { "Could not remove private phone skills." }
}

/** The kept paths, or null when the list is missing; anything that could leave the rootfs is dropped. */
private fun readKeepList(file: File): List<String>? {
    if (!file.isFile) return null
    return file.readLines().map { it.trim() }.filter { it in ResetKeep.ALL }
}

/** Drops what [keep] holds outside [paths]: the latest reset's choice wins. */
private fun pruneKept(keep: File, paths: List<String>) {
    if (!keep.present()) return
    for (rel in ResetKeep.ALL) if (rel !in paths) File(keep, rel).deleteRecursivelySafely()
    keep.deleteEmptyDirs()
}

/**
 * Moves what a reset kept back into the new [rootfs], over the fresh copies (which wait in
 * `keep.trash` until all is back). A failed move puts that path's fresh copy back and throws
 * [KeepFailed]; what is not back yet stays in [keep] for the next install. With [dropFailed] the
 * paths that cannot move are given up instead and [keep] is cleared.
 */
internal fun restoreKept(keep: File, rootfs: File, dropFailed: Boolean = false) {
    val dropped = File(keep.parentFile, "${keep.name}.dropped")
    dropped.deleteRecursivelySafely()
    if (!keep.present()) return
    val trash = File(rootfs.parentFile, "keep.trash")
    trash.deleteRecursivelySafely()
    for (rel in ResetKeep.ALL) {
        val kept = File(keep, rel)
        if (!kept.present()) continue
        val target = File(rootfs, rel)
        val aside = File(trash, rel)
        if (target.present()) {
            aside.parentFile?.mkdirs()
            if (!target.renameTo(aside)) {
                if (dropFailed) continue
                throw KeepFailed(rel)
            }
        }
        target.parentFile?.mkdirs()
        if (!kept.renameTo(target)) {
            if (aside.present()) aside.renameTo(target)
            if (dropFailed) continue
            throw KeepFailed(rel)
        }
    }
    trash.deleteRecursivelySafely()
    if (!dropFailed) {
        keep.deleteEmptyDirs()
        return
    }
    // Out of the restore's way in one step, then deleted; a delete cut short is retried next time.
    if (keep.renameTo(dropped)) dropped.deleteRecursivelySafely() else keep.deleteRecursivelySafely()
}

/** Removes the empty directories of this tree, itself included; files (and symlinks) stay. */
private fun File.deleteEmptyDirs() {
    if (isSymlink() || !isDirectory) return
    listFiles()?.forEach { it.deleteEmptyDirs() }
    if (list()?.isEmpty() == true) delete()
}

/** Publish only a complete marker, after its caller has synced the runtime data. */
internal fun publishRuntimeVersion(base: File, version: String, syncDirectory: (File) -> Unit) {
    val temporary = File(base, "rootfs.version.next")
    Files.deleteIfExists(temporary.toPath())
    writeSynced(temporary, version)
    Files.move(temporary.toPath(), File(base, "rootfs.version").toPath(), ATOMIC_MOVE, REPLACE_EXISTING)
    syncDirectory(base)
}

private fun writeSynced(file: File, text: String) {
    FileOutputStream(file).use { out -> out.write(text.toByteArray(Charsets.UTF_8)); out.fd.sync() }
}
