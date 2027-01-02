package dsh.app.runtime

import java.io.ByteArrayOutputStream
import java.io.IOException
import java.nio.file.Files
import java.util.zip.GZIPOutputStream
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class NativeArchiveTest {
    @get:Rule val tmp = TemporaryFolder()

    private fun entry(name: String, data: String, type: Char = '0'): ByteArray {
        val header = ByteArray(512)
        val bytes = data.toByteArray()
        name.toByteArray().copyInto(header)
        bytes.size.toString(8).padStart(11, '0').toByteArray().copyInto(header, 124)
        header.fill(32, 148, 156)
        header[156] = type.code.toByte()
        "ustar".toByteArray().copyInto(header, 257)
        header.sumOf { it.toInt() and 255 }.toString(8).padStart(6, '0').toByteArray().copyInto(header, 148)
        header[154] = 0
        return header + bytes + ByteArray((512 - bytes.size % 512) % 512)
    }

    private fun gzip(data: ByteArray): ByteArray {
        val stream = ByteArrayOutputStream()
        GZIPOutputStream(stream).use { it.write(data) }
        return stream.toByteArray()
    }

    private val trailer = ByteArray(1024)
    private fun extract(raw: ByteArray, size: Long) {
        TarExtractor(tmp.newFolder()) {}.extract(raw.inputStream(), size)
    }

    @Test fun readsUtf8PaxPathsAndCountsCompressedBytesOnce() {
        val name = "包/" + "directory/".repeat(12) + "名字.js"
        val record = " path=$name\n"
        var length = record.toByteArray().size
        while (length != "$length$record".toByteArray().size) length = "$length$record".toByteArray().size
        val bytes = gzip(entry("PaxHeader", "$length$record", 'x') + entry("ignored", "ok") +
            entry("empty", "") + trailer)
        val target = tmp.newFolder()
        val progress = mutableListOf<Long>()
        TarExtractor(target) { progress += it }.extract(bytes.inputStream(), 2)
        assertEquals("ok", target.resolve(name).readText())
        assertTrue(target.resolve("empty").isFile)
        assertEquals(bytes.size.toLong(), progress.last())
        assertTrue(progress.zipWithNext().all { (before, after) -> before < after })
    }

    @Test fun rejectsDamagedHeaderEvenIfCompressedSizeAndCrcAreConsistent() {
        val entry = entry("original", "js")
        entry[0] = 'p'.code.toByte()
        assertThrows(IllegalArgumentException::class.java) { extract(gzip(entry + trailer), 2) }
    }

    @Test fun rejectsShortOrDamagedTrailersAndIncorrectPayloadTotals() {
        val body = entry("file", "data")
        val valid = gzip(body + trailer)
        assertThrows(IOException::class.java) { extract(valid.copyOf(valid.size - 2), 4) }
        assertThrows(IOException::class.java) { extract(gzip(body + ByteArray(512)), 4) }
        assertThrows(IllegalStateException::class.java) { extract(valid, 5) }
        assertThrows(IllegalArgumentException::class.java) { extract(valid, 3) }
        val bad = valid.copyOf()
        bad[bad.size - 8] = (bad[bad.size - 8].toInt() xor 1).toByte()
        assertThrows(IOException::class.java) { extract(bad, 4) }
    }

    @Test fun rejectsUnexpectedFilesAfterTheEndAndMalformedPaxRecords() {
        assertThrows(IllegalArgumentException::class.java) {
            extract(gzip(entry("a", "1") + trailer + entry("b", "2") + trailer), 1)
        }
        for (record in listOf("10 path=x!", "10 path=x\n10 path=y\n", "00 path=x\n", "99 path=x\n")) {
            val data = entry("header", record, 'x') + entry("ignored", "ok") + trailer
            assertThrows(IllegalArgumentException::class.java) { extract(gzip(data), 2) }
        }
    }

    @Test fun appDataAliasAllowsExtractionWithoutChangingTheExistingHome() {
        val data = tmp.newFolder("data").canonicalFile
        val alias = tmp.newFolder("user").resolve("0")
        Files.createSymbolicLink(alias.toPath(), data.toPath())
        val files = alias.resolve("dsh.go.android/files")
        val home = files.resolve("runtime/rootfs/root/workspace")
        assertTrue(home.mkdirs())
        home.resolve("saved").writeText("kept")
        val base = runtimeBaseDir(files)
        assertEquals(data.resolve("dsh.go.android/files/runtime"), base)
        val stage = base.resolve("staging/deps")
        assertTrue(stage.mkdirs())
        TarExtractor(stage) {}.extract(gzip(entry("modules/example", "test") + trailer).inputStream(), 4)
        assertEquals("test", stage.resolve("modules/example").readText())
        assertEquals("kept", home.resolve("saved").readText())
    }

    @Test fun extractionNeverFollowsAReplacedStagingDirectory() {
        val actual = tmp.newFolder()
        val stage = tmp.newFolder().resolve("stage")
        Files.createSymbolicLink(stage.toPath(), actual.toPath())
        val error = assertThrows(IllegalStateException::class.java) {
            TarExtractor(stage) {}.extract(gzip(entry("file", "data") + trailer).inputStream(), 4)
        }
        assertEquals("stage_path_changed", error.message)
        assertTrue(actual.list()!!.isEmpty())
    }

    @Test fun onlyPublishesRegularFilesOnceIntoAnEmptyDirectory() {
        val entry = entry("mod.js", "xx")
        val root = tmp.newFolder()
        root.resolve("existing").writeText("kept")
        val occupied = assertThrows(IllegalStateException::class.java) {
            TarExtractor(root) {}.extract(gzip(entry + trailer).inputStream(), 2)
        }
        assertEquals("stage_not_empty", occupied.message)
        assertEquals("kept", root.resolve("existing").readText())
        assertThrows(IllegalStateException::class.java) { extract(gzip(entry + entry + trailer), 4) }
        for (kind in listOf('1', '2', '5')) {
            assertThrows(IllegalArgumentException::class.java) { extract(gzip(entry("unexpected", "", kind) + trailer), 0) }
        }
    }
}
