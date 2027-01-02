package dsh.app.runtime

import java.io.File
import java.io.FileOutputStream
import java.io.FilterInputStream
import java.io.IOException
import java.io.InputStream
import java.util.zip.GZIPInputStream

/** Reads the regular files and long PAX paths emitted by runtime/native/build.py into an empty stage. */
internal class TarExtractor(
    private val root: File,
    private val onProgress: (Long) -> Unit,
) {
    private val buffer = ByteArray(64 * 1024)
    private val directories = HashSet<File>()

    fun extract(raw: InputStream, expectedBytes: Long) {
        check(root.canonicalFile == root.absoluteFile) { "stage_path_changed" }
        val contents = root.list() ?: throw IOException("stage_unreadable")
        check(contents.isEmpty()) { "stage_not_empty" }
        val counted = object : FilterInputStream(raw.buffered(buffer.size)) {
            var count = 0L
            override fun read(): Int = super.read().also { if (it >= 0) onProgress(++count) }
            override fun read(b: ByteArray, off: Int, len: Int): Int = super.read(b, off, len).also {
                if (it > 0) {
                    count += it
                    onProgress(count)
                }
            }
        }
        GZIPInputStream(counted, buffer.size).buffered(buffer.size).use { input ->
            readArchive(input, expectedBytes)
            // Reading through the trailer lets gzip verify its CRC.
            while (true) {
                val n = input.read(buffer)
                if (n < 0) break
                require((0 until n).all { buffer[it] == 0.toByte() }) { "data after tar trailer" }
            }
        }
    }

    private fun readArchive(input: InputStream, expectedBytes: Long) {
        val header = ByteArray(512)
        var remaining = expectedBytes
        var extendedPath: String? = null
        while (true) {
            input.fill(header)
            if (header.all { it == 0.toByte() }) {
                check(extendedPath == null && remaining == 0L) { "incomplete JS layer" }
                input.fill(header)
                check(header.all { it == 0.toByte() }) { "invalid tar trailer" }
                return
            }
            val checksum = header.field(148, 8).trim().toInt(8)
            var actual = 0
            for (i in header.indices) actual += if (i in 148..155) 32 else header[i].toInt() and 255
            require(actual == checksum) { "invalid tar checksum" }
            val size = header.field(124, 12).trim().toLong(8)
            val type = header[156].toInt().toChar()
            if (type == 'x') {
                require(extendedPath == null && size in 1..65536)
                val records = ByteArray(size.toInt())
                input.fill(records)
                extendedPath = paxPath(records)
            } else {
                require(type == '0' || type == '\u0000') { "unexpected JS layer entry" }
                require(size in 0..remaining)
                remaining -= size
                val name = extendedPath ?: listOf(header.field(345, 155), header.field(0, 100))
                    .filter { it.isNotEmpty() }.joinToString("/")
                extendedPath = null
                require(name.split('/').none { it.isEmpty() || it == "." || it == ".." }) { "invalid layer path" }
                val file = File(root, name)
                val parent = checkNotNull(file.parentFile)
                if (directories.add(parent)) check(parent.isDirectory || parent.mkdirs()) { "stage_mkdir_failed" }
                check(file.createNewFile()) { "duplicate layer entry" }
                FileOutputStream(file).use { out ->
                    var left = size
                    while (left > 0) {
                        val length = minOf(left, buffer.size.toLong()).toInt()
                        input.fill(buffer, length)
                        out.write(buffer, 0, length)
                        left -= length
                    }
                }
            }
            input.fill(buffer, ((512 - size % 512) % 512).toInt())
        }
    }

    private fun ByteArray.field(offset: Int, size: Int): String {
        var end = offset
        while (end < offset + size && this[end] != 0.toByte()) end++
        return String(this, offset, end - offset, Charsets.UTF_8)
    }

    private fun paxPath(data: ByteArray): String {
        var offset = 0
        var path: String? = null
        while (offset < data.size) {
            var space = offset
            while (space < data.size && data[space].toInt() != 32) space++
            val length = String(data, offset, space - offset, Charsets.US_ASCII).toInt()
            require(length in (space - offset + 3)..(data.size - offset))
            val entry = String(data, space + 1, offset + length - space - 2, Charsets.UTF_8)
            require(data[offset + length - 1] == 10.toByte()) { "invalid PAX record" }
            if (entry.startsWith("path=")) {
                require(path == null) { "duplicate PAX path" }
                path = entry.removePrefix("path=")
            }
            offset += length
        }
        return requireNotNull(path) { "missing extended path" }
    }

    private fun InputStream.fill(bytes: ByteArray, length: Int = bytes.size) {
        var offset = 0
        while (offset < length) {
            val n = read(bytes, offset, length - offset)
            if (n <= 0) throw IOException("truncated JS layer")
            offset += n
        }
    }
}
