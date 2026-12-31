package dsh.app.runtime

import dsh.app.phone.PhoneGuest
import java.io.File

/** Node runs as a direct Android child. Its arguments never pass through a shell. */
internal object NativeLaunch {
    const val TOOLS = "opt/node_modules/@dsh-go/tools/tools.mjs"
    const val ENTRY = "node_modules/@deepseek-ai/dsh/lib/bin.js"

    fun prepare(root: File, libraries: File, port: Int, overrides: Map<String, String>,
                safe: Boolean, phone: Boolean, search: Boolean, auth: Boolean): ProcessBuilder {
        val home = File(root, "root")
        val engine = File(root, "opt/dsh")
        val node = File(libraries, "libdshnode.so")
        check(node.canExecute()) { "native Node launcher unavailable" }
        fun path(guest: String) = File(root, guest.removePrefix("/")).absolutePath
        val argv = mutableListOf(node.absolutePath, "--expose-internals")
        if (!safe) argv += listOf("--import", File(root, TOOLS).toURI().toASCIIString())
        argv += File(engine, ENTRY).absolutePath
        fun patch(file: File) {
            check(file.isFile) { "missing native overlay ${file.name}" }
            argv += listOf("--patch", file.absolutePath)
        }
        if (safe) {
            argv += listOf("--profile", SafeMode.PROFILE, "--from-default-profile", "web")
            patch(File(path(SafeMode.OVERLAY)))
        } else {
            argv += "web"
            if (phone) patch(File(path(PhoneGuest.PATCH)))
            if (auth) patch(AppAuthGuest.file(root))
            if (search) patch(SessionSearchGuest.file(root))
        }
        patch(File(engine, "android.patch.yml"))
        patch(File(path(RuntimePrivacyGuest.PATCH)))
        argv += listOf("--host", "127.0.0.1", "--port", port.toString(), "--no-open")
        val builder = ProcessBuilder(argv).directory(File(home, "workspace"))
        builder.environment().apply {
            clear()
            putAll(overrides)
            put("PATH", "/system/bin")
            put("ANDROID_ROOT", "/system")
            put("ANDROID_DATA", "/data")
            put("HOME", home.absolutePath)
            put("TMPDIR", File(root, "tmp").absolutePath)
            put("DSH_GO_RUNTIME_ROOT", root.canonicalPath)
            put("DSH_HOME", File(home, ".dsh").absolutePath)
            if (safe) SafeMode.ENV.forEach { (key, value) ->
                put(key, if (value.startsWith("/")) path(value) else value)
            }
        }
        return builder
    }
}
