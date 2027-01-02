# 项目架构

小鱼同学是 Android 客户端。Flutter 负责页面与状态，Kotlin 负责 Android 系统交互和本机引擎生命周期，纯 Dart 的 `dsh_client` 负责 DSH 协议。Android 原生 Node.js 子进程在回环地址提供本机接口，模型请求按配置发给所选服务。

```mermaid
flowchart LR
    UI["Flutter 页面与状态"] <-->|"RuntimeBridge：状态和生命周期"| Host["Kotlin Android 宿主"]
    Host -->|"安装与启动"| Runtime["Android Node.js · dsh web"]
    UI <-->|"应用 API 与流式事件"| Client["dsh_client"]
    Client <-->|"HTTP / WebSocket（回环）"| Runtime
    Runtime -->|"模型请求"| Model["所选模型服务"]
    UI <-->|"权限、预览与任务状态"| Phone["Android 手机操控"]
    Runtime <-->|"手机工具桥接"| Phone
```

## 改哪里

| 功能 | 源码入口与职责 |
| --- | --- |
| 应用入口、引导、界面 | [main.dart](../src/flutter/lib/main.dart) 和 [app.dart](../src/flutter/lib/app.dart) 初始化应用；[ui/onboarding](../src/flutter/lib/ui/onboarding/)、[ui/chat](../src/flutter/lib/ui/chat/) 和 [ui/settings](../src/flutter/lib/ui/settings/) 分别管理页面；业务状态放在 [state](../src/flutter/lib/state/) 的相应功能目录。 |
| 聊天协议与连接 | [state/engine/connection_state.dart](../src/flutter/lib/state/engine/connection_state.dart) 根据运行时就绪状态建立本机连接。[dsh_client](../src/packages/dsh_client/README.md) 封装 DSH API、流式订阅与重连，不依赖 Flutter 或 Android。 |
| Android 宿主与运行时 | [DshFlutterEngine.kt](../src/kotlin/dsh/app/DshFlutterEngine.kt) 注册原生通道；[runtime/](../src/kotlin/dsh/app/runtime/) 管理运行时解包、启动、升级、恢复和日志。[Manifest、资源与 Gradle 工程](../src/flutter/android/app/) 在 Flutter 工程内，通过 Gradle 源集接入独立的 Kotlin 目录。 |
| 手机操控 | [Flutter 页面](../src/flutter/lib/ui/phone/) 展示授权与状态，[Android 实现](../src/kotlin/dsh/app/phone/) 管理无障碍、后台显示、任务与权限检查。系统授权状态与后台屏是否已连接分开处理。 |
| 插件 | [插件入口与适配](../src/flutter/lib/plugins/) 管理界面挂载；[插件页面](../src/flutter/lib/ui/plugins/) 管理面向用户的交互。插件由 DSH 引擎加载；核心只管本机引擎，远程连接和执行主机放在插件层。不要让通用插件依赖 Android 界面。 |
| 系统集成 | [更新](../src/flutter/lib/update/)、[诊断与脱敏](../src/flutter/lib/diagnostics/)、[通知](../src/flutter/lib/notify/) 都有独立模块，必要时在 Android 宿主实现系统操作。 |
| 文案 | Flutter 和 Android 原生资源分别维护；见[本地化](i18n.md)。 |

## 上下文与跨对话记忆

两者互不控制。长对话优化由 DSH 的原生压缩处理当前会话；跨对话记忆默认关闭，由 [自动提取与匹配](../src/flutter/lib/state/chat/automatic_memory_policy.dart) 从新发送的用户文字识别支持的事实，不扫旧聊天，也不另发模型请求。原消息仍保留在原聊天，记忆只存结构化条目及来源标识。

[本机记忆库](../src/flutter/lib/state/chat/automatic_memory_store.dart) 按账号、工作区和主题应用更新。替换同一规则时保留完整的条件和例外，可能改口但无法明确提取的旧规则先停止召回。新对话首条消息只在主题、身份和预算可核实的情况下选取完整条目，以临时上下文交给匹配的主模型，不写入聊天正文，也不参与标题生成；无法核实就照常发送原消息。健康等敏感条目只有独立开启出站选项后才可随相关请求发给云端。关闭会停止新召回，清除不会改写已经发送的对话。

## 宿主与引擎

- [Android 宿主](../src/kotlin/dsh/app/runtime/)通过 `DshService` 维护前台服务。`NativeLaunch` 从 Android 的 `nativeLibraryDir` 启动 `libdshnode.so`，加载 `libnode.so`，把 DSH 入口和各项覆盖配置逐个作为参数传入。正常、恢复索引和安全模式使用同一个 Node 进程入口。安全模式使用单独的配置，不启动手机桥。
- [构建脚本](../runtime/native/README.md)从锁定的 npm 依赖构建 `deps.tgz` 和 `dsh.tgz`。`RuntimeInstaller` 按 schema 3 清单校验差异层，再在暂存目录解压并检查文件。`NativeLayers` 在激活成功后写版本标记。只更新 DSH 时复用依赖层。
- 数据目录沿用 `files/runtime/rootfs`，使原有文档 ID 继续有效。`opt/node_modules` 放依赖，`opt/dsh` 放 DSH，`root/.dsh` 保存会话、配置和技能，`root/workspace` 是默认工作区。[LocalPaths](../src/flutter/lib/runtime/local_paths.dart)从 Android 私有目录推导实际路径。旧会话里的 `/root` 在读取时转换，磁盘上的原始头保持不变。访问手机共享目录还要检查本机连接、用户开关和 Android 权限。
- [旧版迁移](../src/kotlin/dsh/app/runtime/LegacyRuntimeMigration.kt)把旧文件链接转换为 Android 能读取的文件，保留用户主目录和救援数据。其他旧系统文件移至 `files/runtime/previous-system`，不会被启动。中断后可重试，确认数据无误后可从本机引擎页单独删除备份。
- 本机提供聊天、文件、内置网页和插件管理。Flutter 终端通过 DSH 的双向通道驱动 node-pty，启动 APK 中的 Bash。Git、Python 和终端都继承应用 UID。手机工具的 Android sh 由用户单独授权。

完整版的 Office 预览由本机 DSH 的 `officeKit/render` 提供，使用 LibreOffice Kit 的 WASM 发行包和 Android 系统字体。引擎资产、构建材料和许可随 DSH 层安装。插件管理使用应用私有目录中的 pnpm 配置和缓存，保留脚本审批。

## RuntimeStatus

`RuntimeStatus` 是 Kotlin 向 Dart 提供的运行时快照，不是聊天连接状态。[RuntimeBridge](../src/flutter/lib/runtime/runtime_bridge.dart) 通过 `dsh/runtime` 调用生命周期方法，通过 `dsh/runtime/events` 接收事件；[RuntimeController](../src/kotlin/dsh/app/runtime/RuntimeController.kt) 负责安装、进程和故障状态。

- 首次安装将随包运行时解包到应用私有目录。
- `bundledOfficeKit` 由 DSH 层的 `officeKit` 标记决定。本机预览同时要求当前安装版本匹配、处于正常模式，且连接允许渲染接口。远程预览只使用该连接的能力。
- 进入 `running` 且已有本机地址与启动令牌后，Dart 才连接 `dsh web`。引擎进程存活不等于会话已连通；RPC 错误或事件重连应在客户端层处理。
- 通道字段调整时同时修改原生生产者、Dart 解码与测试。不要把启动令牌、凭据或完整私有路径写进用户可分享的日志。

Android `namespace` 为 `dsh.app`，`minSdk` 为 26，`targetSdk` 为 36。小鱼同学正式包为 `app.littlefish.android`，测试包为 `app.littlefish.android.test`，DSH 过渡版保留 `dsh.go.android`。三个包分别拥有自己的数据目录和权限。

[跨包迁移](../src/kotlin/dsh/app/runtime/LegacyImportPlugin.kt)从 DSH 设置页导出。运行中的引擎先停机，[导出](../src/kotlin/dsh/app/runtime/LegacyBackupArchive.kt)与安装共用工作线程，在维护锁下生成私有 ZIP 快照。恢复引擎后再交付。两种交付方式共用格式。

- 同机直传只向签名匹配的 `app.littlefish.android` 授予单个临时 URI 的读取权限。[提供程序](../src/kotlin/dsh/app/runtime/LegacyTransferProvider.kt)复核调用方 UID、签名和 30 分钟有效期，首次打开文件描述符后移除临时文件。迁移启动请求只负责唤起接收界面，不能指定文件或 URI。小鱼同学在首次启动或回到前台时核验授权并自动接收。
- 另存 ZIP 和选择 ZIP 使用系统文件选择器。文件未加密，末尾的 SHA-256 和文件数用于检查传输完整性，不能证明来源。只应导入可信文件。

小鱼同学在首次安装引擎前导入。兼容旧版目录时，校验旧包、签名和文档提供程序的能力后，由用户开启维护模式并临时授权 `rootfs:/root`。所有路径共用[文件清单和暂存目录](../src/kotlin/dsh/app/runtime/LegacyHomeImport.kt)。预留引擎安装空间，完成校验后在同一文件系统内将暂存目录重命名为新主目录，遇到已有主目录、保留数据、取消、空间不足或备份损坏时中止。安装与重试会清理未完成的暂存目录。

历史对话保留原始项目标识和日志。在[运行时补丁](../runtime/patches/android-native-paths.diff)和[附件读取](../src/kotlin/dsh/app/files/GuestFiles.kt)中兼容旧包私有主目录路径。外部工作区、恢复索引开关、手机操控技能确认记录、登录与系统授权不在导入范围内。

## 诊断包

诊断 ZIP 在本机生成。先读 `README.txt`，按目录定位问题：

| 目录 | 查什么 |
| --- | --- |
| `model/` | 普通对话的模型请求失败、引擎重试及结果。重试同一模型不等于切换备用模型。 |
| `phone/` | 手机操控和无障碍状态、后台连接事件。已授权不代表通道已连通。 |
| `runtime/` | 本机引擎状态（`status.json`）、启动与退出诊断、安全模式和有限的运行日志。 |
| `app/` | 应用与设备摘要、诊断所需的设置和应用异常。 |

没有记录的项目可以省略。日志只保存排查所需的有限事件，不保存聊天内容、API 密钥、原始服务响应或截图，也不自动上传。普通对话的模型调用由内置 DSH 引擎执行；客户端不能把同模型重试当成模型回退，也不应在收到错误后擅自重发整轮。

## 测试

单元与组件测试跟目录放在 [test/flutter](../test/flutter/)，原生 JVM 测试放在 [test/android/java](../test/android/java/)。算法、状态机和通道数据先用本地测试；权限对话框、Shizuku 和后台屏行为应另用目标 Android 版本真机检查。命令见[开发环境与验证](development.md)。
