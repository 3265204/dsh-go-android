# DSH Go Android

DSH Go 是 [DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness) 的 Android 移动客户端，由 Flutter 界面、Kotlin Android 宿主、Dart 客户端协议和内置 DSH 运行时组成。模型请求由你配置的提供方处理；核心只拥有本地引擎状态，远程连接与执行主机由插件层提供。

本仓库名为 `dsh-go-android`，是社区维护、仅面向 Android 的分支，非官方项目。

# 由于原生代码量太大了，现在整理不完，请各位大佬先别在 pr 里面交新功能，拜托拜托了
QAQ

## 能力

- **本机引擎**：在手机内运行 DSH 运行时，管理本地会话、模型提供方和凭据。
- **对话与交互卡片**：流式回复、时间线干预、代码高亮、图表、表单与网页小应用。
- **插件与连接器**：插件市场、原生插件页面、MCP 服务器，以及飞书、企业微信、钉钉、Notion 等连接器。
- **手机操控**：Android 无障碍、Shizuku/ADB 与系统操作；保留权限检查和显式开关。
- **外观与分享**：Material You 主题、壁纸取色、自定义图标与壁纸、分享卡和加密分享链接。
- **系统集成**：通知、悬浮控制、桌面快捷方式、应用内更新与诊断信息。

伙伴小屋、桌宠、鲸屿、社区、工坊、酒馆、语音伴侣与旧远程界面已移除；相关资源、依赖、原生通道和文档入口已同步清理。

## 目录

```text
flutter/            Flutter 界面、Android 工程胶水与资源
kotlin/             Kotlin 原生源码，包根 dsh.app
packages/dsh_client Dart 客户端协议
runtime/            内置运行时输出
```

- Kotlin 源码只放在 `kotlin/`，通过 Gradle `sourceSets` 接入；`flutter/android` 不放 Kotlin 源码。
- 应用 ID 保持 `dsh.go.android`。
- 界面文案由 `flutter/lib/l10n/parts/` 维护，再运行 `python3 flutter/tool/l10n_merge.py` 生成。

## 验证

```bash
export PATH=/home/admin/AI/cache/flutter-psync/bin:$PATH
export PUB_CACHE=/home/admin/AI/cache/pub-cache
cd flutter && flutter analyze --no-pub

export JAVA_HOME=/home/admin/AI/cache/toolchain/jdk17
export ANDROID_HOME=/home/admin/AI/cache/toolchain/android-sdk
export GRADLE_USER_HOME=/home/admin/AI/cache/toolchain/gradle-home
cd flutter/android && ./gradlew :app:compileX64DebugKotlin
```

详细开发约定见 [AGENTS.md](AGENTS.md) 与 [CONTRIBUTING.md](CONTRIBUTING.md)，素材与许可说明见 [ASSETS.md](ASSETS.md) 和 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 来源与许可

本仓库是 [ccch1mneyyy/dsh-Go](https://github.com/ccch1mneyyy/dsh-Go) 的修改版，原项目版权归原作者及贡献者所有。本仓库自 2026 年 12 月起对原项目进行精简、重构和修改，具体变更见提交记录与源码。

主体代码以 [AGPL-3.0](LICENSE) 发布。第三方代码和素材的来源与许可见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) 和 [ASSETS.md](ASSETS.md)。DSH Go 名称与品牌图形归原作者所有，不在 AGPL 授权范围内，以修改版发布时请更换自有名称和素材。
