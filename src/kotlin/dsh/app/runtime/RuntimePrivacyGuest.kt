package dsh.app.runtime

import java.io.File
import java.nio.file.Files
import java.nio.file.LinkOption
import java.nio.file.StandardCopyOption

/** The model still receives its normal input, but not an additional session-log archive. */
internal object RuntimePrivacyGuest {
    const val PATCH = "/opt/dsh-app/privacy.patch.yml"
    private const val DSH = "/usr/local/bin/dsh "
    private const val HOST = " --host "
    private const val POLICY = "- id: session-log-deepseek\n  config:\n    enabled: false\n"

    fun prepare(rootfs: File) {
        val root = rootfs.canonicalFile
        val target = File(root, PATCH.removePrefix("/"))
        val dir = checkNotNull(target.parentFile)
        check(dir.canonicalFile == dir) { "unexpected privacy patch directory" }
        check(dir.isDirectory || dir.mkdirs()) { "cannot create privacy patch directory" }
        val path = target.toPath()
        if (Files.isRegularFile(path, LinkOption.NOFOLLOW_LINKS) && target.readText() == POLICY) return
        val tmp = Files.createTempFile(dir.toPath(), ".privacy-patch-", ".tmp")
        try {
            Files.write(tmp, POLICY.toByteArray(Charsets.UTF_8))
            Files.move(tmp, path, StandardCopyOption.ATOMIC_MOVE, StandardCopyOption.REPLACE_EXISTING)
        } finally {
            Files.deleteIfExists(tmp)
        }
    }

    /** Apply after the profile's patches, on both normal and rescue launches. */
    fun launchArg(arg: String): String? {
        val command = arg.indexOf(DSH)
        if (command < 0 || arg.indexOf(DSH, command + DSH.length) >= 0) return null
        val at = arg.indexOf(HOST, command + DSH.length)
        if (at < 0 || arg.indexOf(HOST, at + HOST.length) >= 0) return null
        return arg.substring(0, at) + " --patch $PATCH" + arg.substring(at)
    }
}
