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

/** Only before the first install. The installer owns the same worker and never replaces an existing home. */
internal class LegacyHomeImport(
    private val base: File,
    private val source: LegacyHomeSource,
    private val cancelled: () -> Boolean,
    private val freeSpace: () -> Long = { base.usableSpace },
) {
    private val root = File(base, "rootfs")
    private val home = File(root, "root")
    private val stage = pending(base)
    private val buffer = ByteArray(64 * 1024)
    private var count = 0
    private val trees = setOf("workspace", ".dsh/sessions", ".dsh/attachments", ".dsh/skills", ".agents/skills")
    private val files = setOf(
        ".agents/AGENTS.md", ".dsh/storages/workspace.json", ".dsh/storages/dsh_go_workspace_recovery.json", ".dsh/dsh-go/ui.json",
    )

    private fun checkDestination() {
        if (base.absoluteFile != base.canonicalFile || root.absoluteFile != root.canonicalFile ||
            listOf(home, File(base, "rootfs.version"), File(base, "home.carry"), File(base, "rootfs.old"),
                File(base.parentFile, "runtime-keep"), File(base.parentFile, "runtime.reset"))
                .any { Files.exists(it.toPath(), NOFOLLOW_LINKS) }) throw ImportFailure("occupied")
    }

    fun run(): Int {
        count = 0
        checkDestination()
        stage.deleteRecursivelySafely()
        if (!stage.mkdirs()) throw IOException()
        try {
            copy(HOME, stage, "", 0)
            if (count == 0) throw ImportFailure("empty")
            checkDestination()
            if (!root.isDirectory && !root.mkdir()) throw IOException()
            checkCancelled()
            // Both directories are on the same private volume. An interrupted copy never becomes live.
            Files.move(stage.toPath(), home.toPath(), ATOMIC_MOVE)
            return count
        } finally {
            stage.deleteRecursivelySafely()
        }
    }

    private fun checkCancelled() {
        if (cancelled()) throw ImportFailure("cancelled")
    }

    private fun copy(parent: SafDocumentId, dest: File, prefix: String, depth: Int) {
        checkCancelled()
        if (depth > 96) throw ImportFailure("unreadable")
        val entries = source.children(parent)
        val names = HashSet<String>()
        for (entry in entries) {
            checkCancelled()
            val id = parent.child(entry.name)
            if (!names.add(entry.name)) throw ImportFailure("unreadable")
            // Phone skills need their separate confirmation records in the original app.
            if (prefix == ".dsh/skills/" && PhoneSkillDocument.validName(entry.name)) continue
            val path = prefix + entry.name
            val subtree = trees.any { path == it || path.startsWith("$it/") }
            if (!subtree && path !in files && path !in PARENTS) continue
            if ((path in trees || path in PARENTS) && !entry.directory || path in files && entry.directory) {
                throw ImportFailure("unreadable")
            }
            val target = File(dest, entry.name)
            if (entry.directory) {
                if (!target.mkdir()) throw IOException()
                copy(id, target, "$path/", depth + 1)
            } else {
                if (entry.bytes < 0) throw ImportFailure("unreadable")
                if (entry.bytes > freeSpace()) throw ImportFailure("storage")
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
        private val PARENTS = setOf(".dsh", ".dsh/storages", ".dsh/dsh-go", ".agents")
    }
}
