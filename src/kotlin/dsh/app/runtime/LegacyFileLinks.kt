package dsh.app.runtime

import java.io.DataInputStream
import java.io.File
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.file.FileAlreadyExistsException
import java.nio.file.FileVisitResult
import java.nio.file.Files
import java.nio.file.LinkOption.NOFOLLOW_LINKS
import java.nio.file.NoSuchFileException
import java.nio.file.NotLinkException
import java.nio.file.Path
import java.nio.file.SimpleFileVisitor
import java.nio.file.StandardCopyOption.ATOMIC_MOVE
import java.nio.file.StandardCopyOption.COPY_ATTRIBUTES
import java.nio.file.attribute.BasicFileAttributes

/**
 * Read old link formats only when importing the user's directories or finishing an old reset.
 * Never consume a backing object. Sync each batch of independent copies before publishing them
 * so a retry sees either the old name or the completed file. Keep ordinary relative symlinks.
 */
internal class LegacyFileLinks(
    rootfs: File,
    private val sync: () -> Unit,
    private val home: File = File(rootfs, "root"),
    private val freeBytes: () -> Long = { home.usableSpace },
    legacyStore: File = storeOf(rootfs),
) {
    private val root = rootfs.canonicalFile.toPath()
    private val store = legacyStore.toPath()
    private val objects = store.resolve("link")
    private val pool = home.toPath().resolve(".l2s")
    private val original = root.resolve("root/.l2s")
    private data class Copy(val name: Path, val source: Path? = null, val link: Path? = null)

    fun materialize(directories: List<File>, recoverJournal: Boolean = true) {
        for (dir in listOf(store, objects, pool)) {
            if (Files.isSymbolicLink(dir)) throw RuntimeUpgradeBlocked("layout")
        }
        if (recoverJournal && Files.exists(store.resolve("intent"), NOFOLLOW_LINKS)) recoverNewNames()
        val copies = ArrayList<Copy>()
        for (dir in directories) {
            if (Files.notExists(dir.toPath(), NOFOLLOW_LINKS)) continue
            if (dir.parentFile!!.canonicalFile != dir.parentFile!!.absoluteFile) throw RuntimeUpgradeBlocked("layout")
            Files.walkFileTree(dir.toPath(), object : SimpleFileVisitor<Path>() {
                override fun preVisitDirectory(dir: Path, attrs: BasicFileAttributes): FileVisitResult =
                    if (dir == pool) FileVisitResult.SKIP_SUBTREE else FileVisitResult.CONTINUE

                override fun visitFile(file: Path, attrs: BasicFileAttributes): FileVisitResult {
                    if (attrs.isSymbolicLink) resolve(file)?.let { copies.add(it) }
                    return FileVisitResult.CONTINUE
                }
            })
        }
        val need = copies.sumOf { copy -> copy.source?.let { 4096 + (Files.size(it) + 4095) / 4096 * 4096 } ?: 4096L }
        if (need > 0 && freeBytes() < need + (128L shl 20)) throw RuntimeUpgradeBlocked("space")
        for (batch in copies.chunked(256)) {
            val prepared = ArrayList<Pair<Path, Path>>()
            try {
                for ((name, source, link) in batch) {
                    val temp = name.resolveSibling(".dsh-import-" + java.util.UUID.randomUUID())
                    prepared.add(temp to name)
                    if (source != null) Files.copy(source, temp, COPY_ATTRIBUTES, NOFOLLOW_LINKS)
                    else Files.createSymbolicLink(temp, checkNotNull(link))
                }
                sync()
                for ((temp, name) in prepared) Files.move(temp, name, ATOMIC_MOVE)
            } finally {
                for ((temp, _) in prepared) Files.deleteIfExists(temp)
            }
        }
    }

    private fun resolve(file: Path): Copy? {
        var value = Files.readSymbolicLink(file)
        if (value.toString().startsWith(PREFIX)) {
            val token = value.toString().removePrefix(PREFIX)
            if (!TOKEN.matches(token)) throw RuntimeUpgradeBlocked("legacy_links")
            val obj = objects.resolve(token)
            if (Files.isRegularFile(obj, NOFOLLOW_LINKS)) return Copy(file, source = obj)
            if (!Files.isSymbolicLink(obj)) throw RuntimeUpgradeBlocked("legacy_links")
            // A stored symlink is resolved relative to the original name, not to its backing file.
            value = Files.readSymbolicLink(obj)
        }
        var target = destination(file, value)
        if (target.parent == pool) {
            repeat(40) {
                if (target.parent != pool) throw RuntimeUpgradeBlocked("legacy_links")
                if (Files.isRegularFile(target, NOFOLLOW_LINKS)) return Copy(file, source = target)
                if (!Files.isSymbolicLink(target)) throw RuntimeUpgradeBlocked("legacy_links")
                target = destination(target, Files.readSymbolicLink(target))
            }
            throw RuntimeUpgradeBlocked("legacy_links")
        }
        if (value.isAbsolute && value.startsWith("/root") && target.startsWith(root.resolve("root"))) {
            return Copy(file, link = target)
        }
        return if (value != Files.readSymbolicLink(file)) Copy(file, link = value) else null
    }

    private fun destination(name: Path, value: Path): Path {
        val path = when {
            !value.isAbsolute -> name.resolveSibling(value)
            value.startsWith(root) -> value
            else -> root.resolve(value.toString().trimStart('/'))
        }.normalize()
        return if (path.parent == original) pool.resolve(path.fileName) else path
    }

    // Only an interrupted NEW operation in the old link store can have moved a user file.
    private fun recoverNewNames() {
        val input = try { Files.newInputStream(store.resolve("intent")) } catch (_: NoSuchFileException) { return }
        val (token, source, destination) = DataInputStream(input).use { stream ->
            // Pinned format 1's intent_hdr on arm64/x64: uint64 cnt at 8, lengths at 16/20/24,
            // then four padding bytes. Only NEW (3) can have moved an original name out of view.
            val header = ByteBuffer.allocate(32).order(ByteOrder.LITTLE_ENDIAN)
            stream.readFully(header.array())
            if (header.getInt(0) != 0x494c5754) throw IOException("Invalid old link intent")
            if (header.getInt(4) != 3) return
            val tokenSize = header.getInt(16)
            val sourceSize = header.getInt(20)
            val destinationSize = header.getInt(24)
            if (tokenSize !in 1..31 || sourceSize !in 0..4095 || destinationSize !in 0..4095) {
                throw IOException("Invalid old link intent lengths")
            }
            fun text(size: Int) = ByteArray(size).also { stream.readFully(it) }.toString(Charsets.UTF_8)
            val token = text(tokenSize)
            if (!TOKEN.matches(token)) throw IOException("Invalid old link intent token")
            Triple(token, text(sourceSize), text(destinationSize))
        }
        val objectPresent = try {
            Files.readAttributes(objects.resolve(token), BasicFileAttributes::class.java, NOFOLLOW_LINKS)
            true
        } catch (_: NoSuchFileException) { false }
        val work = store.resolve("work")
        val staged = listOf(work.resolve("$token.dst") to destination, work.resolve("$token.src") to source)
        if (objectPresent) {
            for ((entry, recorded) in staged) {
                if (!matchesToken(entry, token)) continue // consumed: never recreate from the recorded path
                val name = recoveryPath(recorded) ?: continue
                try {
                    Files.move(entry, name) // no REPLACE/ATOMIC_MOVE: a later occupant belongs to its writer
                } catch (_: FileAlreadyExistsException) {
                    // Like tawc's NOREPLACE recovery, leave the staged entry parked.
                } catch (_: NoSuchFileException) {
                    // The recorded parent vanished; do not recreate a directory or a name elsewhere.
                }
            }
        } else {
            // NEW never moved the original: discard only its staged/published token names.
            for ((entry, _) in staged) if (matchesToken(entry, token)) Files.delete(entry)
            recoveryPath(destination)?.let { if (matchesToken(it, token)) Files.delete(it) }
        }
    }

    /** Recorded paths are host paths, not guest symlink targets. Resolve only the existing parent:
     * the leaf may be a dangling token, and a renamed parent must not send recovery outside rootfs. */
    private fun recoveryPath(recorded: String): Path? {
        if (recorded.isEmpty()) return null
        val path = root.fileSystem.getPath(recorded)
        if (!path.isAbsolute || !path.normalize().startsWith(root) || path == root) {
            return null
        }
        val parent = try { path.parent.toRealPath() } catch (_: NoSuchFileException) { return null }
        if (!parent.startsWith(root)) return null
        return parent.resolve(path.fileName)
    }

    private fun matchesToken(path: Path, token: String): Boolean = try {
        Files.readSymbolicLink(path).toString() == PREFIX + token
    } catch (_: NoSuchFileException) { false } catch (_: NotLinkException) { false }

    companion object {
        const val PREFIX = "tawcroot:link:"
        private val TOKEN = Regex("[0-9]+(-[0-9]+)?")
        fun storeOf(rootfs: File): File = File(rootfs.canonicalFile.parentFile, "tawcroot")
    }
}
