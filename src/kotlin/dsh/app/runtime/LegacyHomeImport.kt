package dsh.app.runtime

import dsh.app.files.saf.SafDocumentId
import dsh.app.files.saf.SafScope
import dsh.app.phone.skills.PhoneSkillDocument
import java.io.File
import java.io.FileOutputStream
import java.io.InputStream
import java.io.IOException
import java.nio.file.Files
import java.nio.file.LinkOption.NOFOLLOW_LINKS
import java.nio.file.StandardCopyOption.ATOMIC_MOVE

/** The source exposes only read operations. All document IDs are relative to the selected home. */
internal interface LegacyHomeSource {
    data class Entry(val name: String, val directory: Boolean, val bytes: Long, val modified: Long)
    fun children(parent: SafDocumentId): List<Entry>
    fun open(file: SafDocumentId): InputStream
}

internal class ImportFailure(val reason: String) : IOException(reason)

/** SAF and portable backups share exactly the same file selection. */
internal object LegacyHomeSelection {
    const val MAX_DEPTH = 96
    private val trees = setOf("workspace", ".dsh/sessions", ".dsh/attachments", ".dsh/skills", ".agents/skills")
    private val parents = setOf(".dsh", ".dsh/storages", ".dsh/dsh-go", ".agents")
    private val files = setOf(
        ".agents/AGENTS.md", ".dsh/storages/workspace.json", ".dsh/storages/dsh_go_workspace_recovery.json", ".dsh/dsh-go/ui.json",
    )

    fun selected(path: String, directory: Boolean, malformed: String = "unreadable"): Boolean {
        // Phone skills need their separate confirmation records in the original app.
        if (path.startsWith(".dsh/skills/")) {
            val name = path.removePrefix(".dsh/skills/").substringBefore('/')
            if (PhoneSkillDocument.validName(name) || PhoneSkillDocument.legacyName.matches(name)) return false
        }
        if (path in trees || path in parents) {
            if (!directory) throw ImportFailure(malformed)
            return true
        }
        if (path in files) {
            if (directory) throw ImportFailure(malformed)
            return true
        }
        return trees.any { path.startsWith("$it/") }
    }
}

/** Only before the first install. The installer owns the same worker and never replaces an existing home. */
internal class LegacyHomeDestination(
    private val base: File,
    private val installSpace: Long,
    private val freeSpace: () -> Long = { base.usableSpace },
) {
    private val root = File(base, "rootfs")
    private val home = File(root, "root")
    private val stage = LegacyHomeImport.pending(base)

    private fun checkDestination() {
        if (base.absoluteFile != base.canonicalFile || root.absoluteFile != root.canonicalFile ||
            listOf(home, File(base, "rootfs.version"), File(base, "home.carry"), File(base, "rootfs.old"),
                File(base.parentFile, "runtime-keep"), File(base.parentFile, "runtime.reset"))
                .any { Files.exists(it.toPath(), NOFOLLOW_LINKS) }) throw ImportFailure("occupied")
    }

    fun availableBytes(): Long {
        val available = freeSpace() - installSpace
        if (available < 0) throw ImportFailure("storage")
        return available
    }

    private fun directoryFailure(): Nothing {
        // File.mkdir(s) does not expose ENOSPC.
        availableBytes()
        throw IOException()
    }

    fun publish(cancelled: () -> Boolean, copy: (File, Long) -> Int): Int {
        checkDestination()
        stage.deleteRecursivelySafely()
        if (!stage.mkdirs()) directoryFailure()
        try {
            if (cancelled()) throw ImportFailure("cancelled")
            val count = copy(stage, availableBytes())
            if (count == 0) throw ImportFailure("empty")
            checkDestination()
            if (!root.isDirectory && !root.mkdir()) directoryFailure()
            if (cancelled()) throw ImportFailure("cancelled")
            // Directory blocks, allocation rounding and other apps can consume more than the payload.
            availableBytes()
            // Both directories are on the same private volume. An interrupted copy never becomes live.
            Files.move(stage.toPath(), home.toPath(), ATOMIC_MOVE)
            return count
        } finally {
            stage.deleteRecursivelySafely()
        }
    }
}

/** Imports the selected home through its temporary SAF grant. */
internal class LegacyHomeImport(
    private val base: File,
    private val source: LegacyHomeSource,
    private val cancelled: () -> Boolean,
    freeSpace: () -> Long = { base.usableSpace },
    installSpace: Long = 0L,
) {
    private val destination = LegacyHomeDestination(base, installSpace, freeSpace)
    private val buffer = ByteArray(64 * 1024)
    private var count = 0

    fun run(): Int = destination.publish(cancelled) { stage, _ ->
        count = 0
        copy(HOME, stage, "", 0)
        count
    }

    private fun checkCancelled() {
        if (cancelled()) throw ImportFailure("cancelled")
    }

    private fun copy(parent: SafDocumentId, dest: File, prefix: String, depth: Int) {
        checkCancelled()
        if (depth > LegacyHomeSelection.MAX_DEPTH) throw ImportFailure("unreadable")
        val entries = source.children(parent)
        val names = HashSet<String>()
        for (entry in entries) {
            checkCancelled()
            val id = parent.child(entry.name)
            if (!names.add(entry.name)) throw ImportFailure("unreadable")
            val path = prefix + entry.name
            if (!LegacyHomeSelection.selected(path, entry.directory)) continue
            val target = File(dest, entry.name)
            if (entry.directory) {
                if (!target.mkdir()) throw IOException()
                copy(id, target, "$path/", depth + 1)
            } else {
                if (entry.bytes < 0) throw ImportFailure("unreadable")
                if (entry.bytes > destination.availableBytes()) throw ImportFailure("storage")
                source.open(id).use { input ->
                    FileOutputStream(target).use { output ->
                        var remaining = entry.bytes
                        while (true) {
                            checkCancelled()
                            val read = input.read(buffer)
                            if (read < 0) break
                            if (read == 0 || read > remaining) throw ImportFailure("changed")
                            output.write(buffer, 0, read)
                            remaining -= read
                        }
                        if (remaining != 0L) throw ImportFailure("changed")
                        output.fd.sync()
                    }
                }
                if (entry.modified > 0) target.setLastModified(entry.modified)
                count++
            }
        }
        // External editors can still change files while the old engine is locked for maintenance.
        val after = source.children(parent)
        if (entries.size != after.size || entries.toSet() != after.toSet()) throw ImportFailure("changed")
    }

    companion object {
        fun pending(base: File) = File(base, "legacy-import.pending")
        val HOME = SafDocumentId.of(SafScope.ROOTFS, "root")
    }
}
