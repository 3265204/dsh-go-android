package dsh.app.runtime

import dsh.app.files.saf.SafDocumentId
import dsh.app.files.saf.SafScope
import java.io.File
import java.io.FileOutputStream
import java.io.InputStream
import java.io.OutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.file.Files
import java.nio.file.LinkOption.NOFOLLOW_LINKS
import java.nio.file.attribute.BasicFileAttributes
import java.security.MessageDigest
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream

/** A plain ZIP. Its final comment detects corruption, not the identity of the author. */
internal object LegacyBackupArchive {
    private const val MARKER = "DSH-home-v1"
    private const val ROOT = "root/"
    private const val BLOCK = 64 * 1024
    private const val MAX_ENTRIES = 100_000
    private const val MAX_NAMES = 16 * 1024 * 1024
    private const val MAX_BYTES = 256L * 1024 * 1024 * 1024
    private const val MAX_DIRECTORY_BYTES = 64L * 1024 * 1024

    /** Export a stopped, locked home. The caller owns [output] and discards it on failure. */
    fun export(base: File, output: OutputStream, cancelled: () -> Boolean): Int = guarded("unreadable") {
        val home = File(base, "rootfs/root")
        if (home.absoluteFile != home.canonicalFile || !Files.isDirectory(home.toPath(), NOFOLLOW_LINKS)) {
            throw ImportFailure("unreadable")
        }
        val transfer = Transfer(cancelled, Long.MAX_VALUE)
        val footer = Footer(output)
        val sink = object : OutputStream() {
            override fun write(value: Int) = footer.feed(byteArrayOf(value.toByte()), 0, 1)
            override fun write(data: ByteArray, off: Int, len: Int) = footer.feed(data, off, len)
        }
        ZipOutputStream(sink.buffered(BLOCK)).use { zip ->
            transfer.checkCancelled()
            zip.putNextEntry(ZipEntry(MARKER))
            zip.closeEntry()

            fun visit(dir: File, prefix: String) {
                val before = attributes(dir)
                if (!before.isDirectory) throw ImportFailure("changed")
                Files.newDirectoryStream(dir.toPath()).use { children ->
                    for (child in children) {
                        transfer.checkCancelled()
                        val file = child.toFile()
                        val info = attributes(file)
                        if (!info.isRegularFile && !info.isDirectory) continue
                        val path = prefix + file.name
                        if (!LegacyHomeSelection.selected(path, info.isDirectory)) continue
                        transfer.entry(path, info.isDirectory)
                        val name = ROOT + path + if (info.isDirectory) "/" else ""
                        zip.putNextEntry(ZipEntry(name).setLastModifiedTime(info.lastModifiedTime()))
                        if (info.isRegularFile) {
                            Files.newInputStream(child, NOFOLLOW_LINKS).use { input ->
                                transfer.copy(input, zip, info.size())
                            }
                            if (!sameFile(info, attributes(file))) throw ImportFailure("changed")
                        }
                        zip.closeEntry()
                        if (info.isDirectory) visit(file, "$path/")
                    }
                }
                if (!sameFile(before, attributes(dir))) throw ImportFailure("changed")
            }

            visit(home, "")
            if (transfer.files == 0) throw ImportFailure("empty")
            zip.setComment(Footer.RESERVED)
        }
        transfer.checkCancelled()
        footer.finish(transfer)
        transfer.files
    }

    /** Read once from [input], which remains open. Only a complete backup can become the live home. */
    fun importInto(base: File, input: InputStream, cancelled: () -> Boolean): Int = guarded("invalid") {
        LegacyHomeDestination(base, 0L).publish(cancelled) { stage, budget ->
            extract(stage, budget, input, cancelled)
        }
    }

    /** Open a one-shot handoff only after admission checks. Close it before the atomic move. */
    fun importInto(base: File, installSpace: Long, open: () -> InputStream, cancelled: () -> Boolean): Int =
        guarded("unreadable") {
            LegacyHomeDestination(base, installSpace).publish(cancelled) { stage, budget ->
                open().use { input -> guarded("invalid") { extract(stage, budget, input, cancelled) } }
            }
        }

    private fun extract(stage: File, budget: Long, input: InputStream, cancelled: () -> Boolean): Int {
        val transfer = Transfer(cancelled, budget)
        val footer = Footer()
        val source = object : InputStream() {
            override fun read(): Int = input.read().also {
                if (it >= 0) footer.feed(byteArrayOf(it.toByte()), 0, 1)
            }
            override fun read(data: ByteArray, off: Int, len: Int): Int {
                transfer.checkCancelled()
                val n = input.read(data, off, len)
                if (n == 0 && len > 0) throw ImportFailure("invalid")
                if (n > 0) footer.feed(data, off, n)
                return n
            }
        }.buffered(BLOCK)
        ZipInputStream(source).use { zip ->
            if (zip.nextEntry?.name != MARKER || zip.read() != -1) throw ImportFailure("invalid")
            while (true) {
                transfer.checkCancelled()
                val entry = zip.nextEntry ?: break
                if (!entry.name.startsWith(ROOT)) throw ImportFailure("invalid")
                val path = entry.name.removePrefix(ROOT).removeSuffix("/")
                transfer.entry(path, entry.isDirectory)
                if (!LegacyHomeSelection.selected(path, entry.isDirectory, "invalid")) throw ImportFailure("invalid")
                // V1 lists each directory before its children. Exclusive creation rejects
                // duplicate names and file/directory collisions, including empty entries.
                val target = File(stage, path)
                if (entry.isDirectory) {
                    if (zip.read() != -1 || !target.mkdir()) throw ImportFailure("invalid")
                } else {
                    if (!target.parentFile!!.isDirectory || !target.createNewFile()) throw ImportFailure("invalid")
                    FileOutputStream(target).use { output ->
                        transfer.copy(zip, output, entry.size)
                        output.fd.sync()
                    }
                    if (entry.time > 0) target.setLastModified(entry.time)
                }
                zip.closeEntry()
            }
            // ZipInputStream stops at the first central header, even for truncated ZIPs.
            // Bytes already buffered by the inflater have passed through the footer too.
            val start = footer.total
            val buffer = ByteArray(BLOCK)
            while (source.read(buffer) >= 0) {
                if (footer.total - start > MAX_DIRECTORY_BYTES) throw ImportFailure("invalid")
            }
        }
        footer.finish(transfer)
        return transfer.files
    }

    private fun attributes(file: File) =
        Files.readAttributes(file.toPath(), BasicFileAttributes::class.java, NOFOLLOW_LINKS)

    private fun sameFile(a: BasicFileAttributes, b: BasicFileAttributes): Boolean =
        a.fileKey() == b.fileKey() && a.size() == b.size() && a.lastModifiedTime() == b.lastModifiedTime()

    private inline fun guarded(failure: String, action: () -> Int): Int = try {
        action()
    } catch (e: ImportFailure) {
        throw e
    } catch (e: Exception) {
        // Storage-provider errors can contain private names or URIs.
        val message = e.message.orEmpty()
        throw ImportFailure(if ("ENOSPC" in message || "No space left" in message) "storage" else failure)
    }

    private class Transfer(private val cancelled: () -> Boolean, private val space: Long) {
        private val buffer = ByteArray(BLOCK)
        var entries = 0
            private set
        private var names = 0
        private var bytes = 0L
        var files = 0
            private set

        fun checkCancelled() {
            if (cancelled()) throw ImportFailure("cancelled")
        }

        fun entry(path: String, directory: Boolean) {
            names += path.toByteArray().size
            val depth = path.count { it == '/' } + if (directory) 1 else 0
            if (path.isEmpty() || ++entries > MAX_ENTRIES || names > MAX_NAMES ||
                depth > LegacyHomeSelection.MAX_DEPTH) throw ImportFailure("invalid")
            SafDocumentId.of(SafScope.ROOTFS, path)
        }

        private fun checkSize(n: Long) {
            if (n > MAX_BYTES - bytes) throw ImportFailure("invalid")
            if (n > space - bytes) throw ImportFailure("storage")
        }

        fun copy(input: InputStream, output: OutputStream, expected: Long) {
            if (expected >= 0) checkSize(expected)
            val start = bytes
            while (true) {
                checkCancelled()
                val n = input.read(buffer)
                if (n < 0) break
                if (n == 0 || expected >= 0 && bytes - start + n > expected) throw ImportFailure("changed")
                checkSize(n.toLong())
                output.write(buffer, 0, n)
                bytes += n
            }
            if (expected >= 0 && bytes - start != expected) throw ImportFailure("changed")
            files++
        }
    }

    /**
     * The ZIP comment is fixed-width so the writer can replace a reserved suffix without seeking.
     * Hash every byte before that comment, including the central directory and end record.
     */
    private class Footer(private val output: OutputStream? = null) {
        private val digest = MessageDigest.getInstance("SHA-256")
        private val tail = ByteArray(END_SIZE + RESERVED.length)
        private var kept = 0
        var total = 0L
            private set

        fun feed(data: ByteArray, off: Int, len: Int) {
            total += len
            if (total > MAX_BYTES + 1024L * 1024 * 1024) throw ImportFailure("invalid")
            val spill = (kept + len - tail.size).coerceAtLeast(0)
            val old = minOf(spill, kept)
            if (old > 0) emit(tail, 0, old)
            if (spill > old) emit(data, off, spill - old)
            tail.copyInto(tail, 0, old, kept)
            kept -= old
            data.copyInto(tail, kept, off + spill - old, off + len)
            kept += len - (spill - old)
        }

        private fun emit(data: ByteArray, off: Int, len: Int) {
            digest.update(data, off, len)
            output?.write(data, off, len)
        }

        fun finish(transfer: Transfer) {
            // The ordinary end record immediately precedes the comment, including in ZIP64 archives.
            val end = ByteBuffer.wrap(tail).order(ByteOrder.LITTLE_ENDIAN)
            val records = (transfer.entries + 1).coerceAtMost(0xffff).toShort() // includes the V1 marker
            if (kept != tail.size || end.getInt(0) != 0x06054b50 || end.getInt(4) != 0 ||
                end.getShort(8) != records || end.getShort(10) != records ||
                end.getShort(20).toInt() != RESERVED.length) throw ImportFailure("invalid")
            emit(tail, 0, END_SIZE)
            val hash = digest.digest().joinToString("") { "%02x".format(it) }
            val record = ("DSH-END-V1:" + transfer.files.toString().padStart(8, '0') + ":" + hash).toByteArray()
            val expected = if (output == null) record else RESERVED.toByteArray()
            if (!tail.copyOfRange(END_SIZE, kept).contentEquals(expected)) throw ImportFailure("invalid")
            output?.write(record)
            output?.flush()
        }

        companion object {
            private const val END_SIZE = 22
            val RESERVED = "DSH-END-V1:00000000:" + "0".repeat(64)
        }
    }
}
