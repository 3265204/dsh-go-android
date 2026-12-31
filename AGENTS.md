# DSH Go Android 开发约定

[模块与调用链](docs/architecture.md) · [工具链与命令](docs/development.md) · [项目技能](.agents/README.md) · [贡献流程](CONTRIBUTING.md)

## 改动范围

- 先确认任务、分支和现有差异。按[并行协作](docs/development.md#并行协作)分配文件和测试，公共入口由一人整合，不覆盖他人工作。
- 只改必要路径。按职责拆分，不为减少行数增加转发层。
- 删除前检查静态引用、插件注册、平台通道、资源、Manifest、生成器和公开 API。同步清理失效测试与文档，保留有效回归测试、存量数据和升级入口。不恢复已移除的语音识别、桌宠、社区或旧远程页面。
- 欢迎外部 PR。编程助手默认在本地交付差异和验证结果。打包、提交、推送、发布 PR 或评论分别按用户明确授权执行；起草不等于发布。只暂存指定路径，提交标题用 `type: 中文摘要`，不加平台作用域。

## 注释规范

- 代码能说明的内容不写注释。用一两句解释不明显的约束、取舍或失败后果，紧贴相关代码，沿用所在模块的语言。
- Dart 用 `///`、Kotlin 用 KDoc 说明公开接口的契约、边界和副作用；实现细节用 `//`。必要的协议示例只保留最小片段。
- 源码不画字符界面图，不堆装饰分隔线，不重复列出文案、尺寸或版本。确需分节时用短标题；长篇设计和流程图放在 `docs/`。
- 改动时核对注释与实际行为，保留安全约束、兼容原因、版权声明和工具指令，不手改生成文件。

## 模块边界

- Flutter 页面与状态在 `src/flutter/lib/`；纯 Dart 协议在 `src/packages/dsh_client/`，不依赖 Flutter 或 Android。核心管理本机引擎，远程连接和执行主机归插件层，不另加远程协议实现。
- Android 生产 Kotlin 源码放 `src/kotlin/dsh/app/`，包根 `dsh.app`。Gradle 工程与原生资源在 `src/flutter/android/`，通过 [sourceSets](src/flutter/android/app/build.gradle.kts) 接入。保留正式应用 ID `dsh.go.android` 和已发布的启动器别名。
- 测试分别放 `test/flutter/`、`test/android/java/`、`test/tool/`。`runtime/out-native/` 和旧版 `runtime/out/` 是本地构建输入，不是源码或可随意清理的缓存。
- 权限、授权、连接和执行状态分开建模。敏感操作以系统或引擎的实际响应为准，不用静默回退伪装成功。凭据、真实会话、私有路径与设备标识不进入日志、示例和提交。

## 界面与文案

- 延续 Material You 主题与壁纸取色。图标用 `AppIcons`，圆角和间距用 [AppShape 与 AppSpace](src/flutter/lib/ui/theme/shapes.dart)，动效用 [AppMotion](src/flutter/lib/ui/theme/motion.dart)。避免独立配色、玻璃质感和持续装饰动画。
- 对话框走 [showAppDialog](src/flutter/lib/ui/common/app_dialog.dart)，底部弹层走 [showAppSheet](src/flutter/lib/ui/common/app_sheet.dart)。复用公共标题和按钮样式，保留返回、取消、焦点与授权语义。详见[弹层与动效](.agents/skills/flutter-motion/SKILL.md)。
- 设置页用全宽扁平列表，主色分组标题不加圆点。左右留白和细分隔线缩进 24dp，行高基准 56/68dp，不另绘右侧灰色 `value`。大字号时不可截断关键操作。
- 用户提示说明操作、结果和下一步。中文用逗号或顿号，英文用逗号，不用中间点串句。按[本地化指南](docs/i18n.md)同步中英文；只改分片和原生资源，不手改合并 ARB 或生成代码。

## 验证与交付

**未经 Android 真机实测通过，禁止发版，包括预发布。** 对本次候选 APK 按[发布前检查](docs/development.md#发布前检查)验证覆盖安装、启动和本次改动，记录构建号、机型、系统版本和结果。模拟器、自动化测试及 CI 通过均不能替代真机实测。未通过时仅交付本地测试包，不打发布标签、不新建公开发布、不替换线上附件。

按[改动范围](CONTRIBUTING.md#常用检查)先跑聚焦测试，再验证跨层行为。对用户说明实际结果、未运行项及原因。真机安装、Shizuku 授权和后台屏连接不能用桌面测试代替。不要把本地检查写成 CI 结果。
