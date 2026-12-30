// SPDX-FileCopyrightText: 2026 Fei2411 and the DS Bot contributors
// SPDX-License-Identifier: Apache-2.0
// See THIRD_PARTY_NOTICES.md.
// Modified: the `show_view` description and prompt rule (`ds-bot/src/host/tools.js`, `prompt.js`)
// rewritten as Chinese instructions for a ```dsh-ui fenced block in a phone chat.
package dsh.app.runtime

import android.content.Context
import android.net.ConnectivityManager
import android.system.ErrnoException
import android.system.Os
import dsh.app.files.GuestFiles
import dsh.app.phone.PhoneGuest
import java.io.File
import java.io.IOException
import java.net.Inet4Address
import java.net.InetAddress
import java.nio.file.Files
import java.nio.file.LinkOption
import java.nio.file.Path

/** Small files inside the rootfs that must reflect the device before each start. */
object GuestSetup {
    private val FALLBACK_DNS = listOf("223.5.5.5", "119.29.29.29", "8.8.8.8")

    private const val AGENTS_MARKER = "<!-- dsh-app:managed"
    private const val MAX_LINKS = 40

    // l10n:keep agent prompt
    private val AGENTS_MD = ("""
        |<!-- dsh-app:managed — 删除这一行后，DSH App 不再覆盖本文件 -->
        |# 运行环境（DSH 手机版）
        |
        |- 你运行在 Android 手机上的 Ubuntu 24.04 环境里（proot，免 Root）。这里没有可用的沙箱后端（bubblewrap / Landlock 都不可用），`workspace-write` 沙箱模式一定会被拒绝。
""" +
        // l10n:keep agent prompt
        """        |- 需要执行 bash 命令时，直接用 `sandbox_permissions: "danger-full-access"` 申请运行，并用一句话写明理由；不要先试沙箱模式。
        |- 默认工作目录是 `/root/workspace`。{STORAGE_LINE}
        |- 已预装 node / npm / pnpm、python3 / pip、git；npm 和 pnpm 默认用国内镜像 registry.npmmirror.com。缺别的工具可以 `apt-get update && apt-get install -y <包名>`（需要联网）。
        |- 手机屏幕小：回复尽量简洁，代码块不要太宽；用用户使用的语言回答。
        |
        |## 界面与技能
        |
        |- 编写插件时使用官方 cordis-plugin-development 技能和普通 DSH Cordis bundle。手机端只打开 DSH Web 插件主页；不要新增 dshGo 清单或 ctx.dshGo 依赖。App 外观仍用 dsh-go-ui（ui.json）。
        |- 用户报障、排查问题、写 bug 反馈时加载 `dsh-go-support` 技能：它教你怎么读本机诊断、按症状定位、生成脱敏的 issue 草稿。
        |""").trimMargin()

    private val AGENTS_MD_EN = """
        |<!-- dsh-app:managed — Remove this line to prevent DSH App from overwriting this file -->
        |# Runtime environment (DSH mobile app)
        |
        |- You are running in an Ubuntu 24.04 environment (proot, no root required) on an Android phone. There is no usable sandbox backend here (neither bubblewrap nor Landlock is available), and the `workspace-write` sandbox mode will always be rejected.
        |- When you need to run a bash command, request execution directly with `sandbox_permissions: "danger-full-access"` and give a one-sentence reason; do not try sandbox mode first.
        |- The default working directory is `/root/workspace`. {STORAGE_LINE}
        |- node / npm / pnpm, python3 / pip, and git are preinstalled; npm and pnpm use the Chinese mirror registry.npmmirror.com by default. If other tools are missing, you can use `apt-get update && apt-get install -y <package-name>` (requires network access).
        |- Phone screens are small: keep replies as concise as possible and avoid overly wide code blocks; reply in the language the user uses.
        |
        |## Interface and skills
        |
        |- Use the upstream cordis-plugin-development skill and a standard DSH Cordis bundle. The phone opens the plugin page in DSH Web; do not add a dshGo manifest or ctx.dshGo dependency. Use dsh-go-ui (ui.json) for app appearance.
        |- When the user reports an issue, when troubleshooting, or when writing a bug report, load the `dsh-go-support` skill: it explains how to read local diagnostics, investigate by symptom, and generate a redacted issue draft.
        |""".trimMargin()

    /**
     * Appended while 「可视化回复」 is on (default): only what every reply needs to write a
     * ```dsh-ui card. The rest (live cards, every chart kind, ```dsh-app) is the
     * dsh-go-visual skill (app/assets/skills/dsh-go-visual/), which the last line points
     * to. EngineChannel.swift and RuntimeController.ets carry the same Chinese text
     * (app/test/chat/dsh_ui/dsh_ui_skill_examples_test.dart compares them).
     */
    // l10n:keep agent prompt
    private val DSH_UI_SECTION = ("""
        |
        |## 可视化回复（dsh-ui）
        |
        |- 这个 App 能把 ```dsh-ui 围栏里的 JSON 画成原生卡片。只在比文字更清楚时用：比较数值、看趋势或占比、几个关键数字、方案对比、步骤进度、要用户点选；闲聊、单个数字、普通列表都不用。
        |- 写法：第一行单独写 ```dsh-ui，下一行起是 JSON，最后一行单独写 ```。直接写在正文里的 JSON 画不出来。
        |- 先用一两句话给结论，再放卡片；一条回复最多两张，同一份数据不要文字、表格、图表各写一遍。
        |- 围栏里只放一个 JSON 对象，不写注释和尾逗号，不超过 4 KB（交互卡 8 KB）。数据必须真实，估算或示例在 caption 里说明。
        |- 根节点用 stack，先写 type、title（交互卡还有 v、data、calc），最后写 children：卡片边写边出。
        |- 常用组件：stack / row {children}；text {text}；metric {label, value, tone?: good|warn|bad, caption?}；chart {kind: bar|hbar|line|area|donut, categories, series: [{name?, values}], unit?, caption?}（values 与 categories 等长）；compare {items: [{title, badge?, rows: [[名称, 值]]}]}（2–4 项）；steps {items: [{label, status: done|current|todo|failed}]}；callout {text, tone?: info|good|warn|bad}；options {id, options: [{label, description?}], multi?, freetext?}（≤8 项）；confirm {id, confirmLabel?, cancelLabel?}。
""" +
        // l10n:keep agent prompt
        """        |- 例：
        |```dsh-ui
        |{"type":"stack","title":"近 4 个月支出","children":[{"type":"metric","label":"月均","value":"¥4,180"},{"type":"chart","kind":"bar","categories":["5月","6月","7月","8月"],"series":[{"values":[3800,4100,4520,4300]}],"unit":"元"}]}
        |```
        |- 含 options 或 confirm 的卡片放在回复最后，然后结束这一轮；用户的选择会以 "[dsh-ui reply]" 开头的消息发回来。只问一个简单问题时用 ask_user_question。不要用卡片收集密码、密钥或验证码。
        |- 要写交互卡（"v":2，滑块、输入、公式）、题目或表单、函数图 plot、计时器 / 倒计时 / 清单、bar/hbar/line/area/donut 以外的图表，或 ```dsh-app 单文件 HTML 小应用（游戏、动画模拟这类 dsh-ui 做不到的）时，先加载 `dsh-go-visual` 技能，照它写。
        |""").trimMargin()

    private val DSH_UI_SECTION_EN = """
        |
        |## Visual replies (dsh-ui)
        |
        |- This App draws the JSON in a ```dsh-ui fence as a native card. Use one only when it is clearer than text: comparing values, trends or shares, a few key numbers, comparing options, steps and progress, or when the user needs to pick; not for casual conversation, a single number or an ordinary list.
        |- Format: put ```dsh-ui alone on the first line, the JSON from the next line, and ``` alone on the last line. JSON written straight into the reply does not render.
        |- Give the conclusion in one or two sentences first, then the card; at most two cards per reply, and do not repeat the same data in prose, a table and a chart.
        |- Put exactly one JSON object in the fence, with no comments or trailing commas, within 4 KB (8 KB for a live card). The data must be real; say in caption what is estimated or an example.
        |- Use a stack as the root and write type and title first (and v, data, calc for a live card), children last: the card appears as you write it.
        |- Common components: stack / row {children}; text {text}; metric {label, value, tone?: good|warn|bad, caption?}; chart {kind: bar|hbar|line|area|donut, categories, series: [{name?, values}], unit?, caption?} (values as long as categories); compare {items: [{title, badge?, rows: [[name, value]]}]} (2–4 items); steps {items: [{label, status: done|current|todo|failed}]}; callout {text, tone?: info|good|warn|bad}; options {id, options: [{label, description?}], multi?, freetext?} (at most 8); confirm {id, confirmLabel?, cancelLabel?}.
        |- Example:
        |```dsh-ui
        |{"type":"stack","title":"Spending over the last 4 months","children":[{"type":"metric","label":"Monthly average","value":"¥4,180"},{"type":"chart","kind":"bar","categories":["May","June","July","August"],"series":[{"values":[3800,4100,4520,4300]}],"unit":"yuan"}]}
        |```
        |- Put a card with options or confirm at the end of the reply, then end this turn; the user's choice comes back as a message starting with "[dsh-ui reply]". Use ask_user_question for a single simple question. Never use a card to collect passwords, secret keys or verification codes.
        |- Before writing a live card ("v":2: sliders, inputs, formulas), a quiz or form, a plot, a timer / countdown / checklist, a chart kind other than bar/hbar/line/area/donut, or a ```dsh-app single-file HTML mini app (games, animated simulations and other things dsh-ui cannot do), load the `dsh-go-visual` skill and follow it.
        |""".trimMargin()

    // l10n:keep agent prompt
    private val DIAGNOSTICS_SECTION = """
        |
        |## 本机诊断
        |
        |- 用户可从「设置 → 诊断 → 导出日志」把近期运行日志打成 ZIP。App 不会自动把它写进引擎或发送。仅在用户主动提供后检查其时间、版本和设备；不要自行搜索旧的诊断文件或需要高权限的数据。
        |- 数据不足就说明限制。外发前由用户检查并决定，不要原样粘贴秘密、完整日志或用户内容。
        |""".trimMargin()

    private val DIAGNOSTICS_SECTION_EN = """
        |
        |## Local diagnostics
        |
        |- In Settings → Diagnostics → Export logs the person can create a ZIP of recent runtime logs. The App does not publish it to the engine or send it automatically. Check its time, version and device only when the person provides it. Do not search for old reports or data that requires elevated privileges.
        |- State what evidence is missing. The person reviews and chooses whether to share; do not paste secrets, complete logs or private content.
        |""".trimMargin()

    // l10n:keep guest path
    private const val STORAGE_GRANTED_EN = "The user has authorized access to phone storage: internal phone storage is mounted at `/sdcard` (`/root/手机存储` is a shortcut to it; photos are in `/sdcard/DCIM`, and downloads are in `/sdcard/Download`). Before modifying or deleting user files, explain the change and obtain confirmation; put files produced for the user in `/sdcard/Download/DSH-Go/`."
    private const val STORAGE_UNAVAILABLE_EN = "User files such as phone photos and downloads are not in this environment and cannot be seen here; if access is needed, ask the user to turn on \"Access phone files\" in the App's settings."
    private const val DIRECT_ENVIRONMENT_FROM_EN = "Ubuntu 24.04 environment (proot, no root required)"
    private const val DIRECT_ENVIRONMENT_TO_EN = "Ubuntu 24.04 runtime environment (the engine starts directly; bash/git/python/apt tools still run through proot)"
    private const val DIRECT_PATH_NOTE_EN = "\n- File tools, session directories, @ references, AGENTS, and skills use the same full absolute path; that path is also visible under the same name in the shell. Legacy `/root` paths remain available to file tools. Shell output is not rewritten; do not remove path prefixes.\n"

    /** Global DSH instructions ($DSH_HOME/AGENTS.md); left alone once the user removes the marker. */
    fun writeAgentsMd(
        rootfs: File,
        phoneStorage: Boolean,
        phoneControl: Boolean = false,
        visualReplies: Boolean = true,
        directEngine: Boolean = false,
        nativeLocale: String = "zh-CN",
        nativeEngine: Boolean = false,
    ) {
        try {
            val file = File(rootfs, "root/.dsh/AGENTS.md")
            val source = file.takeIf { it.isFile } ?: GuestFiles.resolve(
                rootfs, "/root/.dsh/AGENTS.md", phoneRoot = PhoneStorage.GUEST_PATH,
            )
            val existing = source?.readText()
            if (Files.exists(file.toPath(), LinkOption.NOFOLLOW_LINKS) &&
                existing?.startsWith(AGENTS_MARKER) != true) return
            val english = nativeLocale == "en"
            val instructions = if (english) AGENTS_MD_EN else AGENTS_MD
            val environment = if (nativeEngine) {
                val cwd = File(rootfs, "root/workspace").absolutePath
                if (english) {
                    "$AGENTS_MARKER -->\nDSH runs directly on Android. Use file tools in `$cwd`. " +
                        "Bash, Python, Git and Office are unavailable. {STORAGE_LINE}\n"
                } else {
                    // l10n:keep agent prompt
                    "$AGENTS_MARKER -->\nDSH 在 Android 上直接运行。请使用文件工具访问 `$cwd`。" +
                        "当前环境未提供 Bash、Python、Git 和 Office。{STORAGE_LINE}\n"
                }
            } else if (directEngine) {
                val directInstructions = if (english) {
                    instructions.replace(DIRECT_ENVIRONMENT_FROM_EN, DIRECT_ENVIRONMENT_TO_EN)
                } else {
                    // l10n:keep agent prompt
                    instructions.replace("Ubuntu 24.04 环境里（proot，免 Root）", "Ubuntu 24.04 运行环境里（引擎直接启动，bash/git/python/apt 工具仍经 proot）")
                }
                val pathNote = if (english) DIRECT_PATH_NOTE_EN else {
                    // l10n:keep agent prompt
                    "\n- 文件工具、会话目录、@ 引用、AGENTS 和 skills 使用同一个完整绝对路径；该路径在 shell 内也同名可见。旧的 `/root` 路径仍可用于文件工具。shell 的输出不改写，不要删除路径的前缀。\n"
                }
                directInstructions.replace("`/root/workspace`", "`${rootfs.canonicalPath}/root/workspace`") + pathNote
            } else instructions
            val text = environment.replace(
                "{STORAGE_LINE}",
                if (nativeEngine && phoneStorage) {
                    if (english) {
                        "The user has enabled phone storage at `/sdcard`. Explain changes and ask for confirmation before editing or deleting user files. Save deliverables in `/sdcard/Download/DSH-Go/`."
                    } else {
                        // l10n:keep agent prompt
                        "用户已授权访问手机存储 `/sdcard`。修改或删除用户文件前先说明并确认。给用户的产出文件放到 `/sdcard/Download/DSH-Go/`。"
                    }
                } else if (phoneStorage) {
                    if (english) STORAGE_GRANTED_EN else {
                        // l10n:keep agent prompt
                        "用户已授权访问手机存储：手机内部存储挂载在 `/sdcard`（`/root/手机存储` 是它的快捷方式；相册在 `/sdcard/DCIM`，下载在 `/sdcard/Download`）。改动或删除用户文件前先说明并确认；给用户的产出文件放到 `/sdcard/Download/DSH-Go/`。"
                    }
                } else {
                    if (english) STORAGE_UNAVAILABLE_EN else {
                        // l10n:keep agent prompt
                        "手机相册、下载等用户文件不在这个环境里，看不到；如需访问，请用户在 App 设置里打开「访问手机文件」。"
                    }
                },
            ) + (if (visualReplies) {
                if (english) DSH_UI_SECTION_EN else DSH_UI_SECTION
            } else "") + (if (phoneControl) {
                if (english) PhoneGuest.AGENTS_SECTION_EN else PhoneGuest.AGENTS_SECTION
            } else "") + (if (english) DIAGNOSTICS_SECTION_EN else DIAGNOSTICS_SECTION)
            file.parentFile?.mkdirs()
            // Read shared contents, but publish changes at their guest name.
            if (existing != text) SafeMode.writeAtomic(agentsWriteTarget(rootfs, file), text)
        } catch (_: Exception) {
        }
    }

    private fun agentsWriteTarget(rootfs: File, file: File): File {
        val pool = File(rootfs, "root/.l2s")
        if (!Files.isDirectory(pool.toPath(), LinkOption.NOFOLLOW_LINKS)) return file.canonicalFile
        val directory = pool.canonicalFile.toPath()
        fun entry(path: Path): Path =
            path.parent?.toFile()?.canonicalFile?.toPath()?.resolve(path.fileName) ?: path
        fun target(path: Path, value: Path): Path = entry(path.resolveSibling(value))
        fun completePool(first: Path): Boolean {
            var current = first
            repeat(MAX_LINKS) {
                if (current.parent != directory) return false
                if (Files.isRegularFile(current, LinkOption.NOFOLLOW_LINKS)) return true
                if (!Files.isSymbolicLink(current)) return false
                current = target(current, Files.readSymbolicLink(current))
            }
            return false
        }
        var current = entry(file.toPath().toAbsolutePath())
        repeat(MAX_LINKS) {
            if (current.startsWith(directory)) throw IOException("Cannot replace a shared PRoot object")
            if (!Files.isSymbolicLink(current)) return file.canonicalFile
            val value = Files.readSymbolicLink(current)
            if (value.toString().startsWith(TawcrootLinks.PREFIX)) return file.canonicalFile
            val next = target(current, value)
            if (next.parent == directory) {
                if (!completePool(next)) throw IOException("Incomplete PRoot instructions link")
                return current.toFile()
            }
            current = next
        }
        throw IOException("Too many instructions links")
    }

    /** glibc in the guest reads /etc/resolv.conf; Android has none, so mirror the active network's DNS. */
    fun writeResolvConf(context: Context, rootfs: File): DnsConfigReport =
        writeResolvConfFromNetwork(rootfs, {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            cm.getLinkProperties(cm.activeNetwork)?.dnsServers.orEmpty()
        }, Os::rename)

    internal fun writeResolvConfFromNetwork(
        rootfs: File,
        readNetwork: () -> List<InetAddress>,
        replace: (String, String) -> Unit,
    ): DnsConfigReport {
        var networkRead = DnsNetworkRead.READ
        val addresses = try {
            readNetwork().also { if (it.isEmpty()) networkRead = DnsNetworkRead.EMPTY }
        } catch (_: Exception) {
            networkRead = DnsNetworkRead.FAILED
            emptyList()
        }
        return writeResolvConf(rootfs, pickDns(addresses), replace).copy(networkRead = networkRead)
    }

    /** Up to two of the network's servers, IPv4 first, then the public fallbacks: three in all. */
    fun pickDns(addrs: List<InetAddress>): List<String> {
        val network = addrs.filterNot { it.isLinkLocalAddress }
            .sortedBy { if (it is Inet4Address) 0 else 1 }
            .mapNotNull { it.hostAddress?.substringBefore('%') }.distinct().take(2)
        return (network + FALLBACK_DNS).distinct().take(3)
    }

    fun writeResolvConf(rootfs: File, servers: List<String>): DnsConfigReport =
        writeResolvConf(rootfs, servers, Os::rename)

    internal fun writeResolvConf(
        rootfs: File,
        servers: List<String>,
        replace: (String, String) -> Unit,
    ): DnsConfigReport {
        val requested = servers.take(3).toList()
        val text = buildString {
            appendLine("# written by dsh-app from the device's active network")
            servers.forEach { appendLine("nameserver $it") }
            appendLine("options ${DnsConfigReport.OPTIONS}")
        }
        var stage = DnsConfigStage.PREPARE
        try {
            val etc = File(rootfs, "etc")
            if (!etc.isDirectory && !etc.mkdirs() && !etc.isDirectory) throw IOException("Cannot prepare resolver directory")
            val target = File(etc, "resolv.conf")
            stage = DnsConfigStage.READ
            if (target.isFile && target.readText() == text) return DnsConfigReport(DnsConfigOutcome.UNCHANGED, requested)
            // Swapped in whole while DSH runs; also replaces a symlink (e.g. to systemd-resolved) with a plain file.
            val temp = File(etc, ".resolv.conf.dsh-tmp")
            stage = DnsConfigStage.WRITE
            temp.writeText(text)
            stage = DnsConfigStage.REPLACE
            replace(temp.path, target.path)
            return DnsConfigReport(DnsConfigOutcome.WRITTEN, requested)
        } catch (e: Exception) {
            val error = when (e) {
                is ErrnoException -> DnsConfigError.NATIVE
                is SecurityException -> DnsConfigError.SECURITY
                is IOException -> DnsConfigError.IO
                else -> DnsConfigError.OTHER
            }
            return DnsConfigReport(DnsConfigOutcome.FAILED, requested, stage, error, (e as? ErrnoException)?.errno)
        }
    }
}
