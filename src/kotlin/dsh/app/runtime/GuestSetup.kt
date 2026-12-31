// SPDX-FileCopyrightText: 2026 Fei2411 and the DS Bot contributors
// SPDX-License-Identifier: Apache-2.0
// See THIRD_PARTY_NOTICES.md.
// Modified: the `show_view` description and prompt rule (`ds-bot/src/host/tools.js`, `prompt.js`)
// rewritten as Chinese instructions for a ```dsh-ui fenced block in a phone chat.
package dsh.app.runtime

import dsh.app.phone.PhoneGuest
import java.io.File
import java.nio.file.Files
import java.nio.file.LinkOption

/** Install app-managed instructions without replacing a user-authored file. */
object GuestSetup {
    private const val AGENTS_MARKER = "<!-- dsh-app:managed"

    /**
     * Appended while 「可视化回复」 is on (default): only what every reply needs to write a
     * ```dsh-ui card. The rest (live cards, every chart kind, ```dsh-app) is the
     * dsh-go-visual skill (app/assets/skills/dsh-go-visual/), which the last line points
     * to.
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
    private const val STORAGE_UNAVAILABLE_EN = "User files such as phone photos and downloads are not in this environment and cannot be seen here; if access is needed, ask the user to turn on \"Access phone files\" in the App's settings."
    /** Global DSH instructions ($DSH_HOME/AGENTS.md); left alone once the user removes the marker. */
    fun writeAgentsMd(
        rootfs: File,
        phoneStorage: Boolean,
        phoneControl: Boolean = false,
        visualReplies: Boolean = true,
        nativeLocale: String = "zh-CN",
    ) {
        try {
            val file = File(rootfs, "root/.dsh/AGENTS.md")
            if (Files.isSymbolicLink(file.toPath()) || file.parentFile!!.canonicalFile != file.parentFile!!.absoluteFile) return
            val existing = file.takeIf { it.isFile }?.readText()
            if (Files.exists(file.toPath(), LinkOption.NOFOLLOW_LINKS) &&
                existing?.startsWith(AGENTS_MARKER) != true) return
            val english = nativeLocale == "en"
            val cwd = File(rootfs, "root/workspace").absolutePath
            val environment = if (english) {
                "$AGENTS_MARKER -->\nDSH runs directly on Android. Use file tools in `$cwd`. " +
                    "Use Bash, Git and Python 3 locally. Request approval before running outside the workspace. {STORAGE_LINE}\n"
            } else {
                // l10n:keep agent prompt
                "$AGENTS_MARKER -->\nDSH 在 Android 上直接运行。请使用文件工具访问 `$cwd`。" +
                    "本机提供 Bash、Git 和 Python 3。在工作区外运行命令前先请求授权。{STORAGE_LINE}\n"
            }
            val text = environment.replace(
                "{STORAGE_LINE}",
                if (phoneStorage) {
                    if (english) {
                        "The user has enabled phone storage at `/sdcard`. Explain changes and ask for confirmation before editing or deleting user files. Save deliverables in `/sdcard/Download/DSH-Android/`."
                    } else {
                        // l10n:keep agent prompt
                        "用户已授权访问手机存储 `/sdcard`。修改或删除用户文件前先说明并确认。给用户的产出文件放到 `/sdcard/Download/DSH-Android/`。"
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
            if (existing != text) SafeMode.writeAtomic(file, text)
        } catch (_: Exception) {
        }
    }
}
