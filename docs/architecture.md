# 项目架构

DSH Go 只构建 Android 客户端。Flutter 负责页面与状态，Kotlin 负责 Android 系统交互和本机引擎生命周期，纯 Dart 的 `dsh_client` 负责 DSH 协议。两种本机引擎都通过回环地址提供相同接口，模型请求按配置发给所选服务。

```mermaid
flowchart LR
    UI["Flutter 页面与状态"] <-->|"RuntimeBridge：状态和生命周期"| Host["Kotlin Android 宿主"]
    Host -->|"安装与启动"| Runtime["本机 DSH 运行时（dsh web）"]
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

- 默认构建使用 Linux 运行时，打包输入在 `runtime/out/`，应用 ID 为 `dsh.go.android`。设置 `DSH_NATIVE_ENGINE=1` 时构建 [Android 原生托管版](../runtime/native/README.md)，输入在 `runtime/out-native/`，应用 ID 为 `dsh.go.android.node`。两者各自保存会话、工作区和凭据。原生版单独打包 DSH 代码与依赖，改代码时可以复用依赖层。
- [LocalPaths](../src/flutter/lib/runtime/local_paths.dart) 通过 `guestRoot` 区分 Linux 路径与原生路径。路径只决定引擎如何定位文件。扫描手机下载目录还需要本机连接和「访问手机文件」开关，实际访问由 Android 宿主校验。
- 设置、分享、通知和权限向导直接使用 Android 通道。远程主机提供的能力由插件层判断，历史会话中的工具结果仍按 DSH 协议展示。

## RuntimeStatus

`RuntimeStatus` 是 Kotlin 向 Dart 提供的运行时快照，不是聊天连接状态。[RuntimeBridge](../src/flutter/lib/runtime/runtime_bridge.dart) 通过 `dsh/runtime` 调用生命周期方法，通过 `dsh/runtime/events` 接收事件；[RuntimeController](../src/kotlin/dsh/app/runtime/RuntimeController.kt) 负责安装、进程和故障状态。

- 首次安装将随包运行时解包到应用私有目录。
- 进入 `running` 且已有本机地址与启动令牌后，Dart 才连接 `dsh web`。引擎进程存活不等于会话已连通；RPC 错误或事件重连应在客户端层处理。
- 通道字段调整时同时修改原生生产者、Dart 解码与测试。不要把启动令牌、凭据或完整私有路径写进用户可分享的日志。

Android `namespace` 为 `dsh.app`，正式安装的 `applicationId` 为 `dsh.go.android`；不要为了目录整理而改包标识。Gradle 有意将 `targetSdk` 设为 28，为应用私有目录中的 Linux 可执行文件保留兼容性；当前配置不面向 Google Play。改运行时或 SDK 前应在两个 ABI 验证编译，再上真机验证安装、启动和升级，不能只看 Flutter 测试。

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
