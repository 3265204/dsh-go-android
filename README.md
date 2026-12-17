# DSH Go Android

DSH Go 是 [DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness) 的 Android 移动客户端，由 Flutter 界面、Kotlin Android 宿主、Dart 客户端协议和内置 DSH 运行时组成。模型请求由你配置的提供方处理；核心只拥有本地引擎状态，远程连接与执行主机由插件层提供。

本仓库名为 `dsh-go-android`，是社区维护、仅面向 Android 的分支，非官方项目。

开发入口：[开发文档](docs/README.md)、[架构](docs/architecture.md)、[本地化](docs/i18n.md)。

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
src/flutter/              Flutter 工程：lib、android、assets、shaders、tool
src/kotlin/dsh/app/       Android 原生源码（Kotlin）
src/packages/dsh_client/  Dart 客户端协议
test/flutter/             Flutter 测试，按功能分组
test/android/java/        Android 本地 JVM 测试
runtime/                  本地提供的运行时构建输入（不入库）
```

- Kotlin 源码只放在 `src/kotlin/`，通过 Gradle `sourceSets` 接入；`src/flutter/android` 不放 Kotlin 源码。
- 应用 ID 保持 `dsh.go.android`。
- 界面文案由 `src/flutter/lib/l10n/parts/` 维护，再运行 `python3 src/flutter/tool/l10n_merge.py` 生成。

## 验证

需要 Flutter SDK、Android SDK 和 JDK 17。在仓库根目录执行，先把两个 SDK 放入环境变量，并在 `src/flutter/android/local.properties` 写入本机的 `flutter.sdk` 与 `sdk.dir` 绝对路径。首次启动 Wrapper 需要下载并校验 Gradle 9.3.1。

```bash
(cd src/flutter && flutter pub get && flutter analyze --no-pub)
(cd src/flutter/android && ./gradlew :app:compileArm64DebugKotlin :app:compileX64DebugKotlin)
make test
```

在仓库根目录运行 `make test` 可跑 Flutter、Android JVM 和本地化检查；也可单独运行 `make test-flutter`、`make test-android` 或 `make test-i18n`。Flutter 测试位于工程目录外，需显式指定 `../../test/flutter`。

源码编译不需要运行时。打包前从可信构建方取得与版本和 ABI 匹配的完整运行时，核对校验和，按下方布局放置。仓库不含运行时归档或生成脚本，不能用 ARM64 代替 x64。

```text
runtime/out/<abi>/assets/runtime/manifest.json
runtime/out/<abi>/assets/runtime/<rootfs or base + engine archives>
runtime/out/<abi>/jniLibs/<abi>/{libproot,libproot-loader,libtalloc,libandroid-shmem}.so
```

```bash
# arm64-v8a
(cd src/flutter/android && ./gradlew :app:verifyArm64DebugRuntime)
# x86_64
(cd src/flutter/android && ./gradlew :app:verifyX64DebugRuntime)
```

预检在合并资源前执行，检查 ABI、运行时版本、启动配置、分层清单字段，以及每个归档的文件大小与 SHA-256。清单声明了 `jniLibs` 时，四个必需原生库也逐个校验。校验通过不代表来源可信，也不能代替真机首次启动与升级测试。

## 发布前

- Android 的版本名和 Dart 版本取自 Flutter 的 `pubspec.yaml` 或显式 `--build-name`。发布时指定递增的 `--build-number`，与版本标签和更新清单保持一致。文件命名示例：`dsh-go-android-1.0.1-arm64.apk`。
- Debug 只使用调试签名。Release 须在本机 `src/flutter/android/key.properties` 配置 `storeFile`、`storePassword`、`keyAlias`、`keyPassword`，密钥库使用绝对路径或相对 `src/flutter/android/app/` 的路径。不要提交密钥及密码。运行 `(cd src/flutter/android && ./gradlew :app:verifyReleaseSigning)` 可预检配置是否完整；签名本身由 Android 构建工具验证。
- 旧版若用调试密钥签名，不能用另一把密钥直接覆盖升级。保留原安装和数据，先确认签名迁移方案。源码检查不会更新 `dist/` 下已有的安装包。

详细开发约定见 [AGENTS.md](AGENTS.md) 与 [CONTRIBUTING.md](CONTRIBUTING.md)，素材与许可说明见 [ASSETS.md](ASSETS.md) 和 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 来源与许可

本仓库是 [ccch1mneyyy/dsh-Go](https://github.com/ccch1mneyyy/dsh-Go) 的修改版，原项目版权归原作者及贡献者所有。本仓库自 2026 年 12 月起对原项目进行精简、重构和修改，具体变更见提交记录与源码。

主体代码以 [AGPL-3.0](LICENSE) 发布。第三方代码和素材的来源与许可见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) 和 [ASSETS.md](ASSETS.md)。DSH Go 名称与品牌图形归原作者所有，不在 AGPL 授权范围内，以修改版发布时请更换自有名称和素材。
