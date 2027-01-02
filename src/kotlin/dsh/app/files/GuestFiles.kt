package dsh.app.files

import android.content.Context
import dsh.app.runtime.PhoneStorage
import dsh.app.runtime.LegacyFileLinks
import java.io.File
import java.nio.file.Files
import java.nio.file.LinkOption

/**
 * Resolves native Android engine paths and historical attachment paths. Early reads before
 * migration can still encounter either legacy link format. External storage is opt-in.
 */
object GuestFiles {
    private const val MAX_LINKS = 16
    private val oldRoot = Regex("""^/data/(?:data|user/[0-9]+)/dsh\.go\.android/files/runtime/rootfs(?=/root(?:/|$))""")

    fun rootfs(context: Context): File = File(context.filesDir, "runtime/rootfs")

    /** Host file for a guest or physical-rootfs [path]; null unless it is a readable regular file. */
    fun resolve(context: Context, path: String): File? =
        resolve(rootfs(context), path, PhoneStorage.hostRoot())

    internal fun resolve(rootfs: File, path: String, phoneRoot: String): File? {
        if (!path.startsWith("/")) return null
        val rootPaths = listOf(rootfs.absolutePath, rootfs.canonicalPath)
        // Native media results already name the physical directory before any symlink is followed.
        val initialRoot = rootPaths.firstOrNull { path == it || path.startsWith("$it/") }
        // Imported messages keep their original text. Resolve their old home against this installation only.
        val guest = if (initialRoot == null) oldRoot.replaceFirst(path, "") else path.removePrefix(initialRoot)
        val pending = ArrayDeque(segments(guest))
        if (initialRoot == null && guest != path && ".." in pending) return null
        val resolved = ArrayList<String>()
        var links = 0
        while (pending.isNotEmpty()) {
            val segment = pending.removeFirst()
            when (segment) {
                "", "." -> continue
                ".." -> { if (resolved.isNotEmpty()) resolved.removeAt(resolved.size - 1); continue }
            }
            resolved += segment
            val host = hostOf(rootfs, resolved, phoneRoot)
            val nio = host.toPath()
            if (!Files.isSymbolicLink(nio)) continue
            if (++links > MAX_LINKS) return null
            var target = try { Files.readSymbolicLink(nio).toString() } catch (_: Exception) { return null }
            if (target.startsWith(LegacyFileLinks.PREFIX)) {
                // Shared-storage links must not index the app's private store.
                if (resolved.first() == PhoneStorage.GUEST_PATH.removePrefix("/") || resolved.first() == "storage") return null
                val token = target.removePrefix(LegacyFileLinks.PREFIX)
                if (!Regex("[0-9]+(-[0-9]+)?").matches(token)) return null
                val obj = File(LegacyFileLinks.storeOf(rootfs), "link/$token")
                if (Files.isSymbolicLink(obj.toPath())) {
                    // A hard-linked symlink still resolves from its guest name's parent.
                    target = try { Files.readSymbolicLink(obj.toPath()).toString() } catch (_: Exception) { return null }
                } else {
                    return obj.takeIf { pending.isEmpty() && Files.isRegularFile(it.toPath(), LinkOption.NOFOLLOW_LINKS) && it.canRead() }
                }
            }
            resolved.removeAt(resolved.size - 1)
            if (target.startsWith("/")) {
                val root = rootPaths.firstOrNull { target == it || target.startsWith("$it/") }
                if (root != null) {
                    // PRoot l2s links name the host rootfs, not another guest /data/... path.
                    target = target.removePrefix(root)
                } else if (target.startsWith(phoneRoot)) {
                    val rest = pending.joinToString("/")
                    val file = if (rest.isEmpty()) File(target) else File(target, rest)
                    return file.takeIf { it.isFile && it.canRead() }
                }
                resolved.clear()
            }
            segments(target).reversed().forEach { pending.addFirst(it) }
        }
        val file = hostOf(rootfs, resolved, phoneRoot)
        return file.takeIf { Files.isRegularFile(it.toPath(), LinkOption.NOFOLLOW_LINKS) && it.canRead() }
    }

    /** Host path of resolved guest [segments] (no symlinks left to follow in them). */
    private fun hostOf(rootfs: File, segments: List<String>, phoneRoot: String): File {
        val guest = "/" + segments.joinToString("/")
        val phone = PhoneStorage.GUEST_PATH
        return when {
            guest == phone || guest.startsWith("$phone/") -> File(phoneRoot + guest.removePrefix(phone))
            guest == "/storage" || guest.startsWith("/storage/") -> File(guest)
            else -> File(rootfs, guest.removePrefix("/"))
        }
    }

    private fun segments(path: String): List<String> = path.split('/').filter { it.isNotEmpty() }
}
