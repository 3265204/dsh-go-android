package dsh.app.runtime

import java.io.File
import java.nio.file.Files

/**
 * DSH resolves its own packages in opt/dsh/node_modules and external dependencies
 * one level up. Neither layer owns the workspace, profiles or session store.
 */
internal class NativeLayers(private val base: File) {
    private val root = File(base, "rootfs")
    private val opt = File(root, "opt")
    private val stage = File(base, "staging")

    fun staging(archive: RuntimeArchive): File = when (archive.asset) {
        "deps.tgz" -> File(stage, "deps")
        "dsh.tgz" -> File(stage, "dsh")
        else -> throw RuntimeUpgradeBlocked("manifest")
    }

    private fun directory(archive: RuntimeArchive, installed: Boolean): File {
        val source = if (installed) opt else staging(archive)
        return when (archive.asset) {
            "deps.tgz" -> File(source, "node_modules")
            "dsh.tgz" -> if (installed) File(source, "dsh") else source
            else -> throw RuntimeUpgradeBlocked("manifest")
        }
    }

    private fun valid(dir: File, archive: RuntimeArchive) =
        if (archive.asset == "deps.tgz") {
            File(dir, "node-addon-require-builtin/lib/index.js").isFile &&
                File(dir, NativeLaunch.TOOLS.removePrefix("opt/node_modules/")).isFile &&
                File(dir, "@dsh-go/tools/python.json").isFile && File(dir, "pnpm/bin/pnpm.mjs").isFile
        } else {
            val kit = File(dir, "node_modules/@deepseek-ai/libreoffice-kit")
            val wasm = File(dir, "node_modules/@deepseek-ai/libreoffice-kit-wasm")
            File(dir, NativeLaunch.ENTRY).isFile && File(dir, "android.patch.yml").isFile &&
                (!archive.officeKit || (
                    File(kit, "lib/index.js").isFile && File(kit, "lib/cli.js").isFile &&
                        File(wasm, "assets/dsoffice.wasm").isFile && File(wasm, "assets/dsoffice.data").isFile
                ))
        }

    fun requireStaged(archive: RuntimeArchive) {
        check(valid(directory(archive, installed = false), archive)) { "incomplete native JS layer" }
    }

    fun current(archive: RuntimeArchive): Boolean {
        val dir = directory(archive, installed = true)
        val stamp = File(dir, ".installed-sha256")
        return dir.canonicalFile == dir.absoluteFile && valid(dir, archive) &&
            stamp.isFile && !Files.isSymbolicLink(stamp.toPath()) && stamp.readText() == archive.sha256
    }

    /** A current install only reaches this path for a repair after an engine error.
     * Missing version markers instead resume interrupted activation without re-extracting. */
    fun forInstall(manifest: RuntimeManifest, installedVersion: String?): List<RuntimeArchive> {
        val changed = manifest.archives.filterNot(::current)
        return if (changed.isEmpty() && installedVersion == manifest.runtimeVersion) manifest.archives else changed
    }

    /** Publish the ready marker last. A retry reuses only complete, matching layers. */
    fun activate(changed: List<RuntimeArchive>, version: String, sync: () -> Unit,
                 syncDir: (File) -> Unit = ::syncDirectory, restore: () -> Unit) {
        check(opt.canonicalFile == opt.absoluteFile && (opt.isDirectory || opt.mkdirs()))
        for (archive in changed) {
            val source = directory(archive, installed = false)
            requireStaged(archive)
            File(source, ".installed-sha256").writeText(archive.sha256)
        }
        if (Files.deleteIfExists(File(base, "rootfs.version").toPath())) syncDir(base)
        for (archive in changed) {
            val source = directory(archive, installed = false)
            val dest = directory(archive, installed = true)
            val old = File(stage, "old-" + dest.name)
            if (Files.exists(dest.toPath(), java.nio.file.LinkOption.NOFOLLOW_LINKS)) check(dest.renameTo(old))
            check(source.renameTo(dest)) { "cannot activate native JS layer" }
        }
        for (name in listOf("root/workspace", "tmp")) {
            val dir = File(root, name)
            check(dir.canonicalFile == dir.absoluteFile && (dir.isDirectory || dir.mkdirs()))
        }
        restore()
        sync()
        publishRuntimeVersion(base, version, syncDir)
        stage.deleteRecursivelySafely()
    }
}
