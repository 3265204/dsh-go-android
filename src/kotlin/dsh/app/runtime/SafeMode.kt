package dsh.app.runtime

import java.io.File
import java.io.IOException
import java.nio.file.Files
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/** Whether the next local start uses the rescue profile. */
enum class SafeState(val wire: String) {
    OFF("off"),

    /** Starts use the safe profile until the user asks for normal mode. */
    ON("on"),

    /** Back in normal mode on trial: a counted failure within the first two minutes returns to [ON]. */
    PROBATION("probation");

    companion object {
        fun parse(wire: String?): SafeState = entries.firstOrNull { it.wire == wire } ?: OFF
    }
}

/** The safe-mode state machine, free of Android so it can be checked on the JVM. */
object SafePolicy {
    const val STRIKE_LIMIT = 2
    const val HEALTHY_MS = 120_000L

    /**
     * Delay before restarting a run that was killed from outside after more than a minute up, or
     * null: at most three tries (5 s, 15 s, 45 s) in ten minutes. [recent] holds the earlier tries.
     */
    fun autoRestartDelay(kind: FailureKind, exitCode: Int, upMs: Long?, recent: List<Long>, now: Long): Long? {
        if (kind != FailureKind.KILLED || exitCode == 0 || upMs == null || upMs <= 60_000L) return null
        val count = recent.count { now - it < 600_000L }
        return listOf(5_000L, 15_000L, 45_000L).getOrNull(count)
    }

    /** [mode] is what the caller asked for: "safe", "normal", or null to keep the current mode. */
    fun onStartRequest(state: SafeState, mode: String?): SafeState = when (mode) {
        "safe" -> SafeState.ON
        "normal" -> if (state == SafeState.ON) SafeState.PROBATION else state
        else -> state
    }

    data class Outcome(
        val state: SafeState,
        val strikes: Int,
        /** Start again right away in safe mode. */
        val restartSafe: Boolean,
        val notice: String?,
        /** New value for the "why are we in safe mode" field; null keeps it. */
        val reason: String?,
    )

    fun onFailure(
        state: SafeState, strikes: Int, failure: RunFailure, autoSafe: Boolean,
        probationNotice: String = "正常模式还是起不来，已回到安全模式。", // l10n:keep test default
        autoNotice: String = "DSH 连续两次启动失败，已用安全模式启动。你的对话都在。", // l10n:keep test default
    ): Outcome {
        // Safe-mode runs never count against the main profile; uncounted kinds change nothing.
        if (failure.safeMode || !failure.kind.counts) return Outcome(state, strikes, false, null, null)
        val next = strikes + 1
        return when {
            state == SafeState.PROBATION ->
                Outcome(SafeState.ON, next, true, probationNotice, REASON_PROBATION)
            next >= STRIKE_LIMIT && autoSafe ->
                Outcome(SafeState.ON, next, true, autoNotice, REASON_AUTO)
            else -> Outcome(state, next, false, null, null)
        }
    }

    const val REASON_MANUAL = "manual"
    const val REASON_AUTO = "auto"
    const val REASON_PROBATION = "probation"
}

/** A file in the shared DSH home that also applies to the safe profile. */
data class Hazard(val path: String, val kind: String, val detail: String) {
    fun toMap(): Map<String, Any?> = mapOf("path" to path, "kind" to kind, "detail" to detail)
}

/**
 * The rescue profile: rebuilt from DSH's shipped `web` template on every safe start, with the
 * app's overlay turning off plugin management and live recomposition, plus a briefing that tells
 * the agent what broke and how to repair the main profile.
 */
object SafeMode {
    const val PROFILE = "dsh-app-safe"
    const val GUEST_DIR = "/var/lib/dsh-app/safe-mode"
    const val ORIGINAL_HOME = "/root/.dsh"
    const val HOME = "$GUEST_DIR/home"
    const val OVERLAY = "$GUEST_DIR/overlay.patch.yml"
    const val AGENTS_HOME = "$GUEST_DIR/agents"

    /** The launcher resolves absolute app paths against the private runtime directory. */
    val ENV: Map<String, String> = linkedMapOf(
        "DSH_HOME" to HOME, "DSH_APP_ORIGINAL_HOME" to ORIGINAL_HOME,
        "DSH_AGENTS_HOME" to AGENTS_HOME, "DSH_APP_SAFE_MODE" to "1",
    )

    // l10n:keep agent repair briefing
    const val OVERLAY_YAML = """# dsh-app safe mode overlay (rewritten by the app on every safe start).
# The rescue profile never gains plugins: no plugin installs, no plugin_manager tool backend.
- id: plugin-manager
  disabled: true
- id: tool-plugin-manager
  disabled: true
# rc.1 Standard and Creator presets contain their own plugin-manager tools.
# Keep the shipped PTC preset, which does not need those tools.
- id: preset-standard
  disabled: true
- id: preset-cordis
  disabled: true
- id: agent-preset-registry
  config:
    default: ptc
# No live recomposition: edits to any profile take effect only on the next boot.
- id: hmr
  disabled: true
"""

    // ── Preflight ───────────────────────────────────────────────────────────────────

    /** Files that move aside on request; nothing else is ever renamed. */
    val MOVABLE = listOf("/root/.dsh/cordis.patch.yml", "/root/.dsh/.env", "/root/.env")

    /** DSH 0.2.1's bootstrap-only names (`isBootstrapOnly` in dsh-app-boot): a `.env` setting one stops every profile. */
    private val BOOTSTRAP_NAMES = setOf(
        "PATH", "HOME", "USERPROFILE", "SHELL", "NODE_OPTIONS", "NODE_PATH", "NODE_EXTRA_CA_CERTS",
        "LD_PRELOAD", "LD_LIBRARY_PATH", "LD_AUDIT", "BASH_ENV", "ENV", "SHELLOPTS", "BASHOPTS",
        "PERL5OPT", "PERL5LIB", "PYTHONSTARTUP", "PYTHONPATH", "RUBYOPT", "RUBYLIB", "JAVA_TOOL_OPTIONS",
        "_JAVA_OPTIONS", "JDK_JAVA_OPTIONS", "PYTHONHOME", "GIT_SSH", "GIT_SSH_COMMAND", "GIT_EXTERNAL_DIFF",
        "GIT_PAGER", "GIT_EDITOR", "GIT_ASKPASS", "SSH_ASKPASS", "GIT_CONFIG_GLOBAL", "GIT_CONFIG_SYSTEM",
        "GIT_CONFIG_COUNT", "EDITOR", "VISUAL", "PAGER", "BROWSER", "DEEPSEEK_BASE_URL", "DEEPSEEK_SEARCH_BASE_URL",
        "SSL_CERT_FILE", "SSL_CERT_DIR", "HTTP_PROXY", "HTTPS_PROXY", "ALL_PROXY", "NO_PROXY",
        "REQUESTS_CA_BUNDLE", "CURL_CA_BUNDLE", "NODE_TLS_REJECT_UNAUTHORIZED",
    )
    private val BOOTSTRAP_PREFIXES = listOf("DSH_", "XDG_", "DYLD_", "BASH_FUNC_")
    private val HOME_PROXY_NAMES = setOf("HTTP_PROXY", "HTTPS_PROXY", "ALL_PROXY", "NO_PROXY")
    private val ENV_NAME = Regex("^\\s*(?:export\\s+)?([A-Za-z_][A-Za-z0-9_.-]*)\\s*=")

    /** A patch layer that is only comments, blank lines or `[]`. */
    fun isTrivialPatch(text: String): Boolean {
        val body = text.lineSequence().map { it.trim() }.filter { it.isNotEmpty() && !it.startsWith("#") }.joinToString("")
        return body.isEmpty() || body == "[]"
    }

    /** Names in a `.env` that DSH refuses to start with ([home] = the `$DSH_HOME/.env`, which may set proxies). */
    fun launchOnlyNames(text: String, home: Boolean): List<String> = text.lineSequence()
        .mapNotNull { ENV_NAME.find(it)?.groupValues?.get(1) }
        .filter { name ->
            val upper = name.uppercase(Locale.ROOT)
            val bootstrap = upper in BOOTSTRAP_NAMES || BOOTSTRAP_PREFIXES.any { upper.startsWith(it) }
            bootstrap && !(home && upper in HOME_PROXY_NAMES)
        }
        .distinct()
        .toList()

    fun preflight(
        rootfs: File,
        patchDetail: String = "全局补丁文件：对所有配置（包括安全模式）都生效，可能就是它让 DSH 起不来。", // l10n:keep test default
        envDetail: (List<String>) -> String = { names ->
            "设置了 ${names.joinToString("、")}，DSH 不允许在 .env 里设置这些变量，会拒绝启动。" // l10n:keep test default
        },
    ): List<Hazard> {
        val out = ArrayList<Hazard>()
        readIfFile(rootfs, MOVABLE[0])?.let { text ->
            if (!isTrivialPatch(text)) {
                out += Hazard(MOVABLE[0], "homePatch", patchDetail)
            }
        }
        readIfFile(rootfs, MOVABLE[1])?.let { text ->
            val names = launchOnlyNames(text, home = true)
            if (names.isNotEmpty()) {
                out += Hazard(MOVABLE[1], "homeEnv", envDetail(names))
            }
        }
        readIfFile(rootfs, MOVABLE[2])?.let { text ->
            val names = launchOnlyNames(text, home = false)
            if (names.isNotEmpty()) {
                out += Hazard(MOVABLE[2], "cwdEnv", envDetail(names))
            }
        }
        return out
    }

    data class MoveAsideResult(val moved: List<Pair<String, String>>, val failure: IOException? = null)

    /** Stops at a failed rename; earlier successful moves remain available for the repair briefing. */
    fun moveAside(rootfs: File, guestPaths: List<String>, stamp: String): MoveAsideResult {
        val moved = ArrayList<Pair<String, String>>()
        for (path in guestPaths.distinct()) {
            if (path !in MOVABLE) continue
            val file = guestFile(rootfs, path)
            if (readableFile(rootfs, path) == null) continue
            var target = File(file.parentFile, "${file.name}.off-$stamp")
            var n = 1
            while (target.exists()) target = File(file.parentFile, "${file.name}.off-$stamp-${n++}")
            if (!file.renameTo(target)) {
                return MoveAsideResult(moved, IOException("could not move $path aside; ${moved.size} file(s) already moved"))
            }
            moved += path to (path.substringBeforeLast('/') + "/" + target.name)
        }
        return MoveAsideResult(moved)
    }

    // ── Guest files ─────────────────────────────────────────────────────────────────

    data class Briefing(
        /** The main profile's last failure (not a safe-mode one), if any. */
        val failure: RunFailure?,
        /** [SafePolicy.REASON_AUTO], [SafePolicy.REASON_PROBATION], [SafePolicy.REASON_MANUAL] or null. */
        val reason: String?,
        /** `from → to` guest paths moved aside before this start. */
        val moved: List<String>,
        val lkgAt: Long?,
        val lkgBundles: List<String>,
        val lkgVersions: Map<String, String>,
        /** Output around the failure, tokens already masked. */
        val failureLog: List<String>,
        val timeZone: TimeZone = TimeZone.getDefault(),
    )

    /** Writes the overlay, the agent briefing, the failure data and the repair tool under [GUEST_DIR]. */
    fun prepare(rootfs: File, briefing: Briefing) {
        val dir = realDir(guestFile(rootfs, GUEST_DIR))
        val home = File(dir, "home")
        if (Files.isSymbolicLink(home.toPath()) || (home.exists() && !home.isDirectory)) {
            throw IOException("rescue home must be a real directory: ${home.path}")
        }
        realDir(home)
        val agents = realDir(File(dir, "agents"))
        writeAtomic(File(dir, "overlay.patch.yml"), OVERLAY_YAML)
        writeAtomic(File(agents, "AGENTS.md"), renderBriefing(rootfs, briefing))
        writeAtomic(
            File(dir, "last-failure.log"),
            // l10n:keep agent repair briefing
            if (briefing.failureLog.isEmpty()) "（没有记录到失败时的输出）\n" else briefing.failureLog.joinToString("\n", postfix = "\n"),
        )
        val f = briefing.failure
        val failureFile = File(dir, "failure.json")
        if (f == null) failureFile.delete() else writeAtomic(failureFile, json(f.toMap()) + "\n")
        val lkgFile = File(dir, "lkg.json")
        if (briefing.lkgAt == null) {
            lkgFile.delete()
        } else {
            writeAtomic(lkgFile, json(mapOf("at" to briefing.lkgAt, "bundles" to briefing.lkgBundles, "versions" to briefing.lkgVersions)) + "\n")
        }
    }

    private fun renderBriefing(rootfs: File, b: Briefing): String = buildString {
        val original = guestFile(rootfs, ORIGINAL_HOME).absolutePath
        val rescue = guestFile(rootfs, HOME).absolutePath
        val failureLog = guestFile(rootfs, "$GUEST_DIR/last-failure.log").absolutePath
        val f = b.failure
        // l10n:keep agent repair briefing
        appendLine("<!-- dsh-app:safe-mode — DSH App 每次进入安全模式时重写本文件，改了也会被覆盖 -->")
        // l10n:keep agent repair briefing
        appendLine("# 你现在运行在「安全模式」")
        appendLine()
        appendLine(
            // l10n:keep agent repair briefing
            "用户的正常配置（profile `web`）出了问题。App 用纯净 profile `$PROFILE` 启动了你：只有 DSH 自带组件，" +
                // l10n:keep agent repair briefing
                "没有任何第三方插件，插件管理和热加载都关掉了。原对话、登录和 API Key 保留在原目录，未复制到救援环境；救援助手可能需要重新配置模型。" +
                // l10n:keep agent repair briefing
                "你的任务是帮用户把 `web` 修好，让它能正常启动。",
        )
        appendLine()
        // l10n:keep agent repair briefing
        appendLine("## 这次出了什么事")
        if (f == null) {
            // l10n:keep agent repair briefing
            appendLine("- 用户手动进入了安全模式，App 没有记录到最近的崩溃。先问用户遇到了什么问题，再按下面的步骤查。")
        } else {
            // l10n:keep agent repair briefing
            appendLine("- 时间：${formatTime(f.at, b.timeZone)}；类型：${kindText(f)}；退出码：${f.exitCode}")
            // l10n:keep agent repair briefing
            f.summary?.let { appendLine("- 摘要：`$it`") }
            if (f.kind != FailureKind.LAUNCH_FAILED && f.requiredRows.isNotEmpty()) {
                appendLine(
                    // l10n:keep agent repair briefing
                    "- 没能启动的必需配置行：${f.requiredRows.joinToString("、") { "`$it`" }}。它们是被改坏的官方行，" +
                        // l10n:keep agent repair briefing
                        "请先核对这些行的修改记录。",
                )
            }
            // l10n:keep agent repair briefing
            val suspects = if (f.kind == FailureKind.LAUNCH_FAILED) emptyList() else f.suspects.map { "`$it`（崩溃信息里出现）" } +
                // l10n:keep agent repair briefing
                f.recent.filter { it !in f.suspects }.map { "`$it`（上次正常运行后新启用或升级过）" }
            // l10n:keep agent repair briefing
            appendLine("- 可疑插件：" + if (suspects.isEmpty()) "没能自动判断" else suspects.joinToString("、"))
            // l10n:keep agent repair briefing
            appendLine("- 失败前后的输出（token 已打码）：`$failureLog`")
            // l10n:keep agent repair briefing
            appendLine("- DSH 启动诊断：" + (f.diagnostics?.let { "`$it`（里面可能有密钥，不要整段贴给用户）" } ?: "无"))
        }
        when (b.reason) {
            // l10n:keep agent repair briefing
            SafePolicy.REASON_AUTO -> appendLine("- 进入方式：主配置连续两次启动失败，App 自动进入了安全模式。")
            // l10n:keep agent repair briefing
            SafePolicy.REASON_PROBATION -> appendLine("- 进入方式：用户试过「恢复正常模式」，但正常模式 2 分钟内又崩了，App 自动回到了安全模式。")
            // l10n:keep agent repair briefing
            SafePolicy.REASON_MANUAL -> if (f != null) appendLine("- 进入方式：用户手动进入。")
        }
        if (b.moved.isNotEmpty()) {
            appendLine(
                // l10n:keep agent repair briefing
                "- App 已把这些全局文件改名移开（原配置仍需检查这些文件，工作目录 .env 也可能影响安全模式）：${b.moved.joinToString("；")}。" +
                    // l10n:keep agent repair briefing
                    "修好后和用户确认，再决定要不要改回来。",
            )
        }
        appendLine()
        // l10n:keep agent repair briefing
        appendLine("## 原数据与救援数据")
        // l10n:keep agent repair briefing
        appendLine("- 当前救援目录为 `$rescue`，原数据在 `$original`。原对话和登录信息独立保存。")
        // l10n:keep agent repair briefing
        appendLine("- 原配置位于 `$original/profiles/web/`，包括 package.json 和 cordis.patch.yml。只在用户授权范围内使用文件工具。")
        // l10n:keep agent repair briefing
        appendLine("- 本机使用 Android 原生 Node，没有 Bash、终端或包管理器。不要建议运行命令或安装软件。")
        // l10n:keep agent repair briefing
        appendLine("- 优先让用户在 App 中恢复上次正常的配置或停用第三方插件。手动修改前先说明影响，取得确认并备份。")
        // l10n:keep agent repair briefing
        appendLine("- 不要删除对话、附件和配置。不要读取或展示密钥。日志只摘录必要且已脱敏的错误。")
        // l10n:keep agent repair briefing
        appendLine("- 说明本次变更和撤销步骤，请用户点击「恢复正常模式」验证。正常模式在两分钟内再次崩溃时会回到安全模式。")
    }

    private fun kindText(f: RunFailure): String = when (f.kind) {
        // l10n:keep agent repair briefing
        FailureKind.LAUNCH_FAILED -> "本机运行环境未能执行 DSH（还未打印登录地址）"
        // l10n:keep agent repair briefing
        FailureKind.STARTUP_FAILED -> "启动失败（还没打印登录地址就退出了）"
        // l10n:keep agent repair briefing
        FailureKind.CRASHED_EARLY -> "启动后很快崩溃（打印登录地址 ${f.upSeconds ?: 0} 秒后退出）"
        // l10n:keep agent repair briefing
        FailureKind.CRASHED_LATE -> "运行中崩溃（打印登录地址 ${f.upSeconds ?: 0} 秒后退出）"
        // l10n:keep agent repair briefing
        FailureKind.KILLED -> "被系统结束（没有 DSH 的致命错误信息，可能是内存不足或省电策略）"
        // l10n:keep agent repair briefing
        FailureKind.NO_SPACE -> "存储空间不足"
    }

    fun formatTime(at: Long, zone: TimeZone = TimeZone.getDefault()): String =
        SimpleDateFormat("yyyy-MM-dd HH:mm", Locale.ROOT).apply { timeZone = zone }.format(Date(at))

    /** `yyyyMMdd-HHmmss`, for `.off-` / `.bak-` suffixes. */
    fun stamp(at: Long = System.currentTimeMillis()): String =
        SimpleDateFormat("yyyyMMdd-HHmmss", Locale.ROOT).format(Date(at))

    // ── Small file helpers (plain java.io, so this file runs on the JVM too) ────────

    fun guestFile(rootfs: File, guestPath: String): File = File(rootfs, guestPath.removePrefix("/"))

    private fun readIfFile(rootfs: File, guestPath: String): String? = try {
        readableFile(rootfs, guestPath)?.readText()
    } catch (_: Exception) {
        null
    }

    // Preflight precedes the safe launch's tawc materialization. Resolve bytes for reading;
    // moveAside must still rename the original guest name, never its shared store object.
    private fun readableFile(rootfs: File, guestPath: String): File? = try {
        guestFile(rootfs, guestPath).takeIf { it.isFile }
            ?: dsh.app.files.GuestFiles.resolve(rootfs, guestPath, phoneRoot = PhoneStorage.GUEST_PATH)
    } catch (_: Exception) {
        null
    }

    /** A real directory at [dir]: a symlink or file planted there is removed first (never followed). */
    private fun realDir(dir: File): File {
        if (Files.isSymbolicLink(dir.toPath()) || (dir.exists() && !dir.isDirectory)) {
            if (!dir.delete()) throw IOException("could not remove ${dir.path}")
        }
        if (!dir.isDirectory && !dir.mkdirs()) throw IOException("could not create ${dir.path}")
        return dir
    }

    /** Writes a sibling temp file and renames it over [file] (replacing, not following, a symlink). */
    fun writeAtomic(file: File, text: String) {
        val tmp = File(file.parentFile, ".${file.name}.dsh-app-${System.nanoTime()}.tmp")
        try {
            tmp.writeText(text)
            if (!tmp.renameTo(file)) throw IOException("could not replace ${file.path}")
        } finally {
            if (tmp.exists()) tmp.delete()
        }
    }

    /** Minimal JSON for the guest-side data files (strings, numbers, booleans, lists, maps). */
    fun json(value: Any?): String = when (value) {
        null -> "null"
        is String -> quote(value)
        is Boolean, is Number -> value.toString()
        is Map<*, *> -> value.entries.joinToString(",", "{", "}") { quote(it.key.toString()) + ":" + json(it.value) }
        is Iterable<*> -> value.joinToString(",", "[", "]") { json(it) }
        else -> quote(value.toString())
    }

    private fun quote(s: String): String = buildString {
        append('"')
        for (c in s) {
            when {
                c == '"' -> append("\\\"")
                c == '\\' -> append("\\\\")
                c == '\n' -> append("\\n")
                c == '\r' -> append("\\r")
                c == '\t' -> append("\\t")
                c < ' ' -> append(String.format(Locale.ROOT, "\\u%04x", c.code))
                else -> append(c)
            }
        }
        append('"')
    }
}
