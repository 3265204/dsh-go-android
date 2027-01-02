package dsh.app.runtime

import dsh.app.files.saf.SafDocumentId
import dsh.app.files.saf.SafScope
import dsh.app.runtime.LegacyHomeSource.Entry
import java.io.ByteArrayInputStream
import java.io.File
import java.io.IOException
import java.io.InputStream
import java.nio.file.Files
import java.nio.file.LinkOption.NOFOLLOW_LINKS
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class LegacyHomeImportTest {
    @get:Rule val tmp = TemporaryFolder()
    private val base by lazy { tmp.newFolder().canonicalFile.resolve("runtime") }
    private val home get() = base.resolve("rootfs/root")
    private val stage get() = base.resolve("legacy-import.pending")

    private class MemoryHome : LegacyHomeSource {
        private val dirs = mutableMapOf("" to mutableListOf<Entry>())
        private val files = mutableMapOf<String, ByteArray>()
        val listed = mutableListOf<String>()
        val opened = mutableListOf<String>()
        var listing: (String, List<Entry>) -> List<Entry> = { _, entries -> entries }
        var stream: (String, ByteArray) -> InputStream = { _, bytes -> bytes.inputStream() }

        fun directory(path: String) {
            if (path in dirs) return
            val parent = path.substringBeforeLast('/', "")
            directory(parent)
            dirs.getValue(parent).add(Entry(path.substringAfterLast('/'), true, 0, 0))
            dirs[path] = mutableListOf()
        }

        fun file(path: String, data: ByteArray = path.toByteArray(), size: Long = data.size.toLong()) {
            val parent = path.substringBeforeLast('/', "")
            directory(parent)
            dirs.getValue(parent).add(Entry(path.substringAfterLast('/'), false, size, MODIFIED))
            files[path] = data
        }

        private fun path(id: SafDocumentId): String {
            check(id.scope == SafScope.ROOTFS && id.segments.firstOrNull() == "root")
            return id.segments.drop(1).joinToString("/")
        }

        override fun children(parent: SafDocumentId): List<Entry> {
            val dir = path(parent)
            listed.add(dir)
            return listing(dir, dirs.getValue(dir).toList())
        }

        override fun open(file: SafDocumentId): InputStream {
            val name = path(file)
            opened.add(name)
            return stream(name, files.getValue(name))
        }
    }

    private fun sample() = MemoryHome().apply { file("workspace/document") }

    private fun File.present() = Files.exists(toPath(), NOFOLLOW_LINKS)

    private fun assertUnpublished() {
        assertFalse("partial home published", home.present())
        assertFalse("staging tree left behind", stage.present())
    }

    private fun expectFailure(reason: String, operation: () -> Unit) {
        val failure = assertThrows(ImportFailure::class.java) { operation() }
        assertEquals(reason, failure.reason)
        assertFalse(stage.present())
        if (reason != "occupied") assertFalse(home.present())
    }

    @Test fun importsOnlySelectedSubtreesAndExactFilesWithTheirContentsAndTimestamps() {
        val selected = listOf(
            "workspace/项目/文稿.txt", ".dsh/attachments/chat/image.png", ".dsh/skills/local/SKILL.md",
            ".agents/skills/custom/tools/run.sh", ".agents/AGENTS.md", ".dsh/storages/workspace.json",
            ".dsh/storages/dsh_go_workspace_recovery.json", ".dsh/dsh-go/ui.json",
        )
        val excluded = listOf(
            "workspace-old/document", ".dsh/.env", ".dsh/profiles/default/settings.json",
            ".dsh/sessions-old/chat", ".dsh/storages/workspace.json.backup", ".dsh/dsh-go/state.json",
            ".dsh/skills/phone-weather/SKILL.md", ".agents/cache/item", ".ssh/config", ".cache/engine",
            ".dsh/skills/phone-task-0123456789abcdef0123456789abcdef/SKILL.md",
        )
        val session = ".dsh/sessions/2026/01/session.zst"
        val payload = ByteArray(150_013) { (it * 19).toByte() }
        val source = MemoryHome().apply {
            selected.forEach { file(it) }
            excluded.forEach { file(it) }
            file(session, payload)
            file("workspace/empty", byteArrayOf())
            directory("workspace/empty-dir")
            listing = { path, entries ->
                if (listed.count { it == path } == 1) entries else entries.reversed()
            }
            stream = { _, bytes ->
                assertFalse(home.present())
                bytes.inputStream()
            }
        }
        assertEquals("rootfs:/root", LegacyHomeImport.HOME.toString())
        assertEquals(selected.size + 2, LegacyHomeImport(base, source, { false }).run())
        assertEquals((selected + session + "workspace/empty").toSet(), source.opened.toSet())
        for (path in selected) assertEquals(path, home.resolve(path).readText())
        assertArrayEquals(payload, home.resolve(session).readBytes())
        assertEquals(MODIFIED, home.resolve(session).lastModified())
        assertTrue(home.resolve("workspace/empty").isFile)
        assertEquals(0L, home.resolve("workspace/empty").length())
        assertTrue(home.resolve("workspace/empty-dir").isDirectory)
        for (path in excluded) assertFalse(home.resolve(path).present())
        assertFalse(".dsh/profiles" in source.listed)
        assertFalse(".ssh" in source.listed)
        assertFalse(stage.present())
    }

    @Test fun emptySelectionNeverInstallsAnEmptyHome() {
        val source = MemoryHome().apply {
            directory("workspace/empty-dir")
            file(".dsh/profiles/other")
        }
        expectFailure("empty") { LegacyHomeImport(base, source, { false }).run() }
        assertTrue(source.opened.isEmpty())
    }

    @Test fun shortOrLongStreamsDiscardEvenPreviouslyCopiedFiles() {
        for (size in listOf(0L, 2L, 4L, 1L shl 34)) {
            val source = sample().apply { file("workspace/second", byteArrayOf(1, 2, 3), size) }
            expectFailure("changed") { LegacyHomeImport(base, source, { false }, { Long.MAX_VALUE }).run() }
            assertEquals(listOf("workspace/document", "workspace/second"), source.opened)
        }
    }

    @Test fun directoryTruncationNewEntriesAndMetadataChangesAbortTheWholeCopy() {
        val changes = listOf<(List<Entry>) -> List<Entry>>(
            { emptyList() },
            { it + Entry("new", false, 1, MODIFIED) },
            { it + it.single() },
            { listOf(it.single().copy(modified = MODIFIED + 1)) },
            { listOf(it.single().copy(bytes = 0)) },
        )
        for (change in changes) {
            val source = sample().apply {
                listing = { path, entries ->
                    if (path == "workspace" && opened.isNotEmpty()) change(entries) else entries
                }
            }
            expectFailure("changed") { LegacyHomeImport(base, source, { false }).run() }
        }
    }

    @Test fun invalidSizesDuplicateNamesWrongKindsAndExcessiveDepthFailClosed() {
        val malformed = listOf(
            MemoryHome().apply { file("workspace/a", size = -1) },
            sample().apply { file("workspace/document") },
            MemoryHome().apply { file("workspace") },
            MemoryHome().apply { file(".dsh/storages") },
            MemoryHome().apply { directory(".dsh/dsh-go/ui.json") },
            MemoryHome().apply { file("workspace/" + "d/".repeat(100) + "too-deep") },
        )
        for (source in malformed) {
            expectFailure("unreadable") { LegacyHomeImport(base, source, { false }).run() }
        }
    }

    @Test fun invalidDocumentNamesNeverReachTheFileSystemOrOpenASourceStream() {
        for (name in listOf("..", "%2e%2E", "../sibling", "sub/name", "a\\b", "/absolute")) {
            val source = sample().apply {
                listing = { path, entries ->
                    if (path == "workspace") listOf(entries.single().copy(name = name)) else entries
                }
            }
            assertThrows(IllegalArgumentException::class.java) { LegacyHomeImport(base, source, { false }).run() }
            assertTrue(source.opened.isEmpty())
            assertUnpublished()
        }
    }

    @Test fun cancellationBeforeListingDuringStreamingAndBeforePublicationLeavesNoPartialHome() {
        val before = sample()
        expectFailure("cancelled") { LegacyHomeImport(base, before, { true }).run() }
        assertTrue(before.listed.isEmpty())

        var startedReading = false
        var closed = false
        val during = MemoryHome().apply {
            file("workspace/big", ByteArray(160_000))
            stream = { _, bytes ->
                object : ByteArrayInputStream(bytes) {
                    override fun read(buffer: ByteArray, offset: Int, length: Int): Int {
                        startedReading = true
                        return super.read(buffer, offset, length)
                    }
                    override fun close() { closed = true }
                }
            }
        }
        expectFailure("cancelled") { LegacyHomeImport(base, during, { startedReading }).run() }
        assertTrue(closed)

        val last = sample()
        expectFailure("cancelled") {
            LegacyHomeImport(base, last, { last.listed.count { it.isEmpty() } >= 2 }).run()
        }
        assertEquals(1, last.opened.size)
    }

    @Test fun checksRemainingSpaceBeforeEveryOpenAndAllowsAnExactFit() {
        val source = MemoryHome().apply {
            file("workspace/first", ByteArray(5))
            file("workspace/second", ByteArray(3))
        }
        expectFailure("storage") {
            LegacyHomeImport(base, source, { false }, { if (source.opened.isEmpty()) 5L else 2L }).run()
        }
        assertEquals(listOf("workspace/first"), source.opened)
        assertEquals(2, LegacyHomeImport(base, source, { false }, { 5L }).run())
    }

    @Test fun retriesAfterProviderFailureDoNotPublishEmptyHomesOrCountDiscardedFiles() {
        val source = sample().apply {
            file("workspace/link")
            stream = { path, bytes ->
                if (path.endsWith("/link")) throw IOException("unreadable link")
                bytes.inputStream()
            }
        }
        val importer = LegacyHomeImport(base, source, { false })
        assertThrows(IOException::class.java) { importer.run() }
        assertUnpublished()
        assertEquals(listOf("workspace/document", "workspace/link"), source.opened)
        source.listing = { _, _ -> emptyList() }
        expectFailure("empty") { importer.run() }
        source.listing = { _, entries -> entries.filterNot { it.name == "link" } }
        assertEquals(1, importer.run())
        assertFalse(home.resolve("workspace/link").present())
    }

    @Test fun installedCarriedOrRetiredDataBlocksImportBeforeAnySourceAccess() {
        val markers = listOf(
            home.resolve("workspace/existing"), base.resolve("rootfs.version"),
            base.resolve("home.carry"), base.resolve("rootfs.old"),
            base.parentFile!!.resolve("runtime-keep"), base.parentFile!!.resolve("runtime.reset"),
        )
        for (marker in markers) {
            marker.parentFile!!.mkdirs()
            marker.writeText("existing")
            val source = sample()
            expectFailure("occupied") { LegacyHomeImport(base, source, { false }).run() }
            assertTrue(source.listed.isEmpty())
            assertEquals("existing", marker.readText())
            if (marker == markers.first()) assertTrue(home.deleteRecursively()) else assertTrue(marker.delete())
        }
    }

    @Test fun rechecksTheDestinationAfterCopyingAndPreservesANewlyCreatedHome() {
        val source = sample().apply {
            stream = { _, bytes ->
                assertTrue(home.mkdirs())
                home.resolve("existing").writeText("untouched")
                bytes.inputStream()
            }
        }
        expectFailure("occupied") { LegacyHomeImport(base, source, { false }).run() }
        assertEquals("untouched", home.resolve("existing").readText())
        assertFalse(home.resolve("workspace").present())
    }

    @Test fun rejectsRedirectedRuntimeOrRootAndEvenADanglingHomeLink() {
        val outside = tmp.newFolder().canonicalFile
        val marker = outside.resolve("keep").apply { writeText("untouched") }
        for (link in listOf(base, base.resolve("rootfs"), home)) {
            link.parentFile!!.mkdirs()
            val target = if (link == home) outside.resolve("missing") else outside
            Files.createSymbolicLink(link.toPath(), target.toPath())
            val source = sample()
            expectFailure("occupied") { LegacyHomeImport(base, source, { false }).run() }
            assertTrue(source.listed.isEmpty())
            assertTrue(Files.isSymbolicLink(link.toPath()))
            assertTrue(link.delete())
        }
        assertEquals("untouched", marker.readText())
        assertEquals(listOf("keep"), outside.list()!!.toList())
    }

    @Test fun staleStagingDirectoryAndLinksAreRemovedWithoutFollowingThem() {
        val outside = tmp.newFolder().canonicalFile
        val marker = outside.resolve("keep").apply { writeText("untouched") }
        assertTrue(stage.mkdirs())
        stage.resolve("partial").writeText("old")
        Files.createSymbolicLink(stage.resolve("link").toPath(), outside.toPath())
        expectFailure("cancelled") { LegacyHomeImport(base, sample(), { true }).run() }
        assertEquals("untouched", marker.readText())

        Files.createSymbolicLink(stage.toPath(), outside.toPath())
        assertEquals(1, LegacyHomeImport(base, sample(), { false }).run())
        assertEquals("untouched", marker.readText())
        assertEquals(listOf("workspace"), home.list()!!.toList())
        assertEquals("workspace/document", home.resolve("workspace/document").readText())
        assertFalse(stage.present())
    }

    private companion object {
        const val MODIFIED = 1_700_000_000_000L
    }
}
