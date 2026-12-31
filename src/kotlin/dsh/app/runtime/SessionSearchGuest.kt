package dsh.app.runtime

import java.io.File
import java.io.IOException

/** Keep message search on DSH's per-store index. The pre-0.4 query database has a different schema. */
object SessionSearchGuest {
    const val PATCH = "/opt/dsh-app/search.patch.yml"

    // l10n:keep guest config comment
    val PATCH_YAML = """# dsh-app: message search (搜索对话). The DSH App rewrites this file at every engine start and
# passes it with --patch on normal launches (never in safe mode). Edits do not survive.
- id: session-search-sqlite
  config:
    indexThinking: false
    indexToolResults: false
"""

    fun file(rootfs: File) = File(rootfs, PATCH.removePrefix("/"))

    /** Writes the overlay; false when it could not be written, so this launch leaves it out. Cleanup is best effort. */
    fun writeFiles(rootfs: File): Boolean {
        val target = file(rootfs)
        return try {
            val dir = target.parentFile ?: throw IOException("no parent for ${target.path}")
            if (!dir.isDirectory && !dir.mkdirs()) throw IOException("could not create ${dir.path}")
            if (!target.exists() || target.readText() != PATCH_YAML) {
                val tmp = File(dir, ".${target.name}.dsh-app-${System.nanoTime()}.tmp")
                try {
                    tmp.writeText(PATCH_YAML)
                    tmp.setReadable(true, false)
                    if (!tmp.renameTo(target)) throw IOException("could not replace ${target.path}")
                } finally {
                    if (tmp.exists()) tmp.delete()
                }
            }
            true
        } catch (_: Exception) {
            target.delete()
            false
        }
    }
}
