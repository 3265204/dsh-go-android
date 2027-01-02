package dsh.app.runtime

import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.io.OutputStream
import java.nio.file.Files
import java.nio.file.LinkOption.NOFOLLOW_LINKS
import java.security.MessageDigest
import java.util.Random
import java.util.zip.ZipEntry
import java.util.zip.ZipFile
import java.util.zip.ZipOutputStream
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class LegacyBackupArchiveTest {
    @get:Rule val tmp = TemporaryFolder()
    private val source by lazy { tmp.newFolder().canonicalFile.resolve("runtime") }
    private val base by lazy { tmp.newFolder().canonicalFile.resolve("runtime") }
    private val original get() = source.resolve("rootfs/root")
    private val restored get() = base.resolve("rootfs/root")
    private val pending get() = LegacyHomeImport.pending(base)

    private fun write(path: String, body: ByteArray = path.toByteArray()) = original.resolve(path).apply {
        parentFile!!.mkdirs()
        writeBytes(body)
    }

    private fun export(): ByteArray {
        val sink = ByteArrayOutputStream()
        LegacyBackupArchive.export(source, sink) { false }
        return sink.toByteArray()
    }

    private fun restore(bytes: ByteArray) = LegacyBackupArchive.importInto(base, bytes.inputStream()) { false }

    private fun failure(reason: String, action: () -> Unit) {
        val error = assertThrows(ImportFailure::class.java) { action() }
        assertEquals(reason, error.reason)
        assertEquals(reason, error.message)
        assertNull(error.cause)
        assertFalse(Files.exists(pending.toPath(), NOFOLLOW_LINKS))
        if (reason != "occupied") assertFalse(Files.exists(restored.toPath(), NOFOLLOW_LINKS))
    }

    @Test fun ordinaryZipRoundTripKeepsOnlySupportedDataAndLeavesBothStreamsOpen() {
        val selected = listOf(
            "workspace/项目/说明.md", ".dsh/attachments/v1/files/image.png", ".dsh/skills/mine/SKILL.md",
            ".agents/skills/tool/SKILL.md", ".agents/AGENTS.md", ".dsh/dsh-go/ui.json",
            ".dsh/storages/workspace.json", ".dsh/storages/dsh_go_workspace_recovery.json",
        )
        val excluded = listOf(
            "workspace-old/a", ".dsh/skills/phone-weather/SKILL.md", ".dsh/.env", ".dsh/cordis.patch.yml",
            ".dsh/skills/phone-task-0123456789abcdef0123456789abcdef/SKILL.md",
            ".dsh/profiles/keys", ".ssh/id_rsa", ".dsh/storages/workspace.json.bak", ".dsh/dsh-go/other",
        )
        selected.forEach { write(it) }
        excluded.forEach { write(it) }
        val session = ".dsh/sessions/项目/聊天/v4.jsonl.zstd"
        val payload = ByteArray(440_117).also { Random(17).nextBytes(it) }
        val file = write(session, payload)
        assertTrue(file.setLastModified(1_700_000_000_000L))
        write("workspace/empty", byteArrayOf())
        assertTrue(original.resolve("workspace/empty-dir").mkdir())
        Files.createSymbolicLink(original.resolve("workspace/link").toPath(), original.resolve(".dsh/.env").toPath())
        Files.createSymbolicLink(original.resolve("workspace/directory-link").toPath(), tmp.newFolder().toPath())
        Files.createSymbolicLink(original.resolve("workspace/missing").toPath(), original.resolve("gone").toPath())

        val output = object : ByteArrayOutputStream() {
            override fun close() = fail("Caller owns output")
        }
        val count = selected.size + 2
        assertEquals(count, LegacyBackupArchive.export(source, output) { false })
        val bytes = output.toByteArray()
        ZipFile(tmp.newFile().apply { writeBytes(bytes) }).use { zip ->
            assertTrue(zip.comment.startsWith("DSH-END-V1:"))
            assertEquals("DSH-home-v1", zip.entries().nextElement().name)
            val names = zip.entries().asSequence().filterNot { it.isDirectory }.map { it.name }.toSet()
            val payloadNames = (selected + session + "workspace/empty").map { "root/$it" }
            assertEquals((payloadNames + "DSH-home-v1").toSet(), names)
            assertArrayEquals(payload, zip.getInputStream(zip.getEntry("root/$session")).use { it.readBytes() })
        }
        val input = object : ByteArrayInputStream(bytes) {
            override fun close() = fail("Caller owns input")
            override fun read(b: ByteArray, off: Int, len: Int): Int = super.read(b, off, minOf(len, 31))
        }
        assertEquals(count, LegacyBackupArchive.importInto(base, input) { false })
        for (path in selected) assertEquals(path, restored.resolve(path).readText())
        for (path in excluded) assertFalse(restored.resolve(path).exists())
        assertTrue(restored.resolve("workspace/empty-dir").isDirectory)
        assertEquals(0L, restored.resolve("workspace/empty").length())
        assertArrayEquals(payload, restored.resolve(session).readBytes())
        assertEquals(file.lastModified(), restored.resolve(session).lastModified())
        assertArrayEquals(payload, file.readBytes())
        assertFalse(pending.exists())
    }

    @Test fun truncatedOrCorruptHeadersPayloadDirectoryAndCommentNeverPublish() {
        write("workspace/file", ByteArray(150_005).also { Random(11).nextBytes(it) })
        val bytes = export()
        for (length in listOf(0, 4, bytes.size / 2, bytes.size - 150, bytes.size - 1)) {
            failure("invalid") { restore(bytes.copyOf(length)) }
        }
        for (offset in listOf(0, bytes.size / 2, bytes.size - 125, bytes.lastIndex)) {
            val damaged = bytes.clone()
            damaged[offset] = (damaged[offset].toInt() xor 1).toByte()
            failure("invalid") { restore(damaged) }
        }
        failure("invalid") { restore(bytes + byteArrayOf(0)) }
        assertEquals(1, restore(bytes))
    }

    // Supply a correct comment independently so path and record validation are exercised directly.
    private fun fixture(vararg names: String, count: Int = names.count { !it.endsWith('/') },
                        header: String = "DSH-home-v1", mutate: (ByteArray) -> Unit = {}): ByteArray {
        val output = ByteArrayOutputStream()
        val prefix = "DSH-END-V1:" + count.toString().padStart(8, '0') + ":"
        ZipOutputStream(output).use { zip ->
            for (name in listOf(header) + names) {
                zip.putNextEntry(ZipEntry(name))
                zip.closeEntry()
            }
            zip.setComment(prefix + "0".repeat(64))
        }
        val data = output.toByteArray()
        mutate(data)
        val digest = MessageDigest.getInstance("SHA-256")
        digest.update(data, 0, data.size - prefix.length - 64)
        digest.digest().joinToString("") { "%02x".format(it) }.toByteArray().copyInto(data, data.size - 64)
        return data
    }

    @Test fun evenWithValidChecksumsRejectsUnlistedOrMalformedPathsWrongKindsAndCounts() {
        val workspace = "root/workspace/"
        for (path in listOf(
            "../escape", "root/workspace/../../escape", "/root/workspace/absolute", "root/workspace/%2e%2e",
            "root/workspace/dir\\escape", "root/workspace//x", "root/workspace/./x", "other/file",
            "root/.dsh/profiles/", "root/.dsh/.env", "root/.dsh/skills/phone-weather/",
            "root/.agents/AGENTS.md/", "root/workspace", "root/workspace/missing/leaf",
        )) {
            failure("invalid") { restore(fixture(workspace, workspace + "valid", path)) }
        }
        failure("invalid") { restore(fixture(workspace, workspace + "f", count = 2)) }
        val badEndCount = fixture(workspace, workspace + "f") { data ->
            val end = data.size - 22 - 84
            data[end + 10] = 2
        }
        failure("invalid") { restore(badEndCount) }
        failure("invalid") { restore(fixture(workspace, workspace + "f", header = "DSH-home-v2")) }
        failure("invalid") { restore(fixture("root/.dsh/", "root/.dsh/skills/", "root/.dsh/skills/phone-weather/")) }
        failure("empty") { restore(fixture(workspace)) }
        assertFalse(base.resolve("escape").exists())
        assertEquals(1, restore(fixture(workspace, workspace + "f")))
    }

    @Test fun duplicateEntryAndFileDirectoryCollisionNeverOverwriteTheFirstItem() {
        val dir = "root/workspace/"
        failure("invalid") { restore(fixture(dir, dir + "x", dir + "x/")) }
        val duplicate = fixture(dir, dir + "a", dir + "b") { data ->
            val old = (dir + "b").toByteArray()
            for (index in 0..data.size - old.size) {
                if (data[index] == old.first() && data.copyOfRange(index, index + old.size).contentEquals(old)) {
                    data[index + old.lastIndex] = 'a'.code.toByte()
                }
            }
        }
        failure("invalid") { restore(duplicate) }
    }

    @Test fun refusesExcessiveDepthOnBothSides() {
        val deep = "workspace/" + "x/".repeat(96)
        write(deep + "item")
        failure("invalid") { export() }
        val dirs = (0..96).map { "root/workspace/" + "x/".repeat(it) }
        failure("invalid") { restore(fixture(*dirs.toTypedArray(), "root/${deep}item")) }
    }

    @Test fun cancellationDuringStreamingDiscardsPartialDataAndAPartialBackupCannotBeImported() {
        write("workspace/big", ByteArray(350_000).also { Random(19).nextBytes(it) })
        val partial = ByteArrayOutputStream()
        failure("cancelled") { LegacyBackupArchive.export(source, partial) { partial.size() > 0 } }
        failure("invalid") { restore(partial.toByteArray()) }
        val bytes = export()
        val input = bytes.inputStream()
        failure("cancelled") { LegacyBackupArchive.importInto(base, input) { input.available() < bytes.size / 2 } }
        failure("cancelled") { LegacyBackupArchive.importInto(base, bytes.inputStream()) { true } }
        assertEquals(1, restore(bytes))
    }

    @Test fun spaceBudgetAppliesToActualInflatedBytesAcrossFilesWithUnknownSizes() {
        write("workspace/first", ByteArray(32_768))
        write("workspace/second", ByteArray(32_768))
        val archive = export()
        assertTrue(archive.size < 32_768)
        val smallVolume = object : File(base.path) {
            override fun getUsableSpace() = 65_535L
        }
        failure("storage") { LegacyBackupArchive.importInto(smallVolume, archive.inputStream()) { false } }
        assertEquals(2, restore(archive))
    }

    @Test fun reservesAllRuntimeLayersBeforeOpeningAndWhileInflatingThenRechecksBeforePublishing() {
        val reserve = requiredRuntimeInstallSpace(listOf(
            RuntimeArchive("deps.tgz", 200, "", 1_000, 10_000),
            RuntimeArchive("dsh.tgz", 100, "", 800, 2_000),
        ))
        val payload = ByteArray(32_768)
        val originalFile = write("workspace/data", payload)
        val archive = export()
        var free = reserve - 1
        val volume = object : File(base.path) {
            override fun getUsableSpace() = free
        }
        failure("storage") {
            LegacyBackupArchive.importInto(volume, reserve, { throw AssertionError("Consumed handoff") }) { false }
        }

        free = reserve + payload.size - 1
        failure("storage") {
            LegacyBackupArchive.importInto(volume, reserve, { archive.inputStream() }) { false }
        }

        fun attempt(remaining: Long): Int {
            free = reserve + payload.size
            val handoff = object : ByteArrayInputStream(archive) {
                override fun close() {
                    assertFalse(restored.exists())
                    free = remaining
                }
            }
            return LegacyBackupArchive.importInto(volume, reserve, { handoff }) { false }
        }
        failure("storage") { attempt(reserve - 1) }
        assertArrayEquals(payload, originalFile.readBytes())
        assertEquals(1, attempt(reserve))
        assertArrayEquals(payload, restored.resolve("workspace/data").readBytes())
    }

    @Test fun refusesOccupiedHomesAndSymlinkedDestinationsAndCleansStaleStageWithoutFollowingLinks() {
        write("workspace/new")
        val archive = export()
        val outside = tmp.newFolder()
        val sentinel = outside.resolve("existing").apply { writeText("keep") }
        assertTrue(base.mkdir())
        Files.createSymbolicLink(base.resolve("rootfs").toPath(), outside.toPath())
        failure("occupied") { restore(archive) }
        Files.delete(base.resolve("rootfs").toPath())
        Files.createSymbolicLink(pending.toPath(), outside.toPath())
        assertEquals(1, restore(archive))
        val existing = restored.resolve("workspace/new").apply { writeText("local") }
        failure("occupied") { restore(archive) }
        assertEquals("local", existing.readText())
        assertEquals("keep", sentinel.readText())
        assertFalse(pending.exists())
    }

    @Test fun anEmptySelectionCannotCreateAnExportAndProviderErrorsAreRedacted() {
        write(".dsh/.env")
        failure("empty") { export() }
        write("workspace/data")
        for ((error, reason) in listOf("private filename" to "unreadable", "ENOSPC: file" to "storage")) {
            val failed = object : OutputStream() {
                override fun write(b: Int) { throw IOException(error) }
            }
            failure(reason) { LegacyBackupArchive.export(source, failed) { false } }
        }
    }
}
