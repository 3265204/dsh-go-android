# 开发环境与验证

命令均从仓库根目录执行，适用于 macOS 和 Linux。Flutter 工程在 `src/flutter/`，Android Studio 可打开 `src/flutter/android/`。请保留整个仓库：Gradle 通过源集引用 `src/kotlin/` 和 `test/android/java/`，Flutter 通过相对路径依赖 `src/packages/dsh_client/`。

## 配置工具链

| 目标 | 准备 |
| --- | --- |
| 只检查本地化资源 | Python 3 和 Make。运行 `make test-i18n` 即可，不需要 Flutter。 |
| 开发 Flutter 界面 | 安装 Python 3 和 Make，让 `flutter` 在 `PATH` 上可用。当前[依赖清单](../src/flutter/pubspec.yaml)和[锁文件](../src/flutter/pubspec.lock)要求 Flutter ≥ 3.47.0、Dart ≥ 3.13.4 且低于 4。 |
| 编译 Kotlin、执行 JVM 测试 | 在 Flutter 环境上安装 JDK 17 和 Android SDK，配置 `JAVA_HOME`、`ANDROID_HOME`。平台和 NDK 版本取自 Flutter SDK。首次运行 [Gradle Wrapper](../src/flutter/android/gradle/wrapper/gradle-wrapper.properties) 会下载并校验 Gradle 9.3.1。 |
| 生成 APK | 另需与目标 ABI 匹配的 DSH 运行时；Release 还需本机签名配置。 |

用 `flutter --version` 和 `flutter doctor -v` 检查环境。为 Gradle 创建本机文件 `src/flutter/android/local.properties`，用真实绝对路径替换示例值，不要提交：

```properties
flutter.sdk=/absolute/path/to/flutter
sdk.dir=/absolute/path/to/android/sdk
```

首次拉取、依赖变更或运行 `flutter clean` 后，从根目录执行 `make setup-flutter`。它先准备 `src/flutter/build/l10n/` 下的本地化输入，再执行 `flutter pub get`。IDE 和直接调用 Gradle 前也先执行这一步。依赖已缓存时，可以用 `make setup-flutter PUB_GET_ARGS="--offline --enforce-lockfile"` 离线初始化。锁文件变化时，先核对 SDK 和依赖版本。

## 运行检查

完整的源码检查不需要运行时归档或发布密钥：

```sh
make analyze-flutter
(cd src/flutter/android && ./gradlew :app:compileArm64DebugKotlin :app:compileX64DebugKotlin)
make test
```

[Makefile](../Makefile) 的 `make test` 依次覆盖本地化、Flutter 和 Android JVM 测试，不包含静态分析、APK 打包或真机验证。 SDK 和依赖已缓存时，可加 `PUB_GET_ARGS="--offline --enforce-lockfile" GRADLE_ARGS=--offline`。

| 改动 | 快速验证 |
| --- | --- |
| Flutter 设置页 | 完成初始化后运行 `(cd src/flutter && flutter test --no-pub ../../test/flutter/settings)`；全量用 `make test-flutter`。测试位于工程外，不能省略路径。 |
| 客户端通信 | `(cd src/packages/dsh_client && dart pub get && dart analyze)`，再运行受影响的 Flutter 会话和连接测试。 |
| Kotlin 或平台通道 | `make test-android` 对应 `:app:testX64DebugUnitTest`，在开发机执行，不是模拟器测试。通道变更还要验证 Dart 对端。 |
| 翻译 | `make i18n-check` 只读校验；`make test-i18n` 加跑校验器测试。修改 Flutter 分片后先执行 `make i18n`，见[本地化](i18n.md)。 |
| 应用内用户指南 | 完成初始化后运行 `(cd src/flutter && flutter test --no-pub ../../test/flutter/guide_bundle_test.dart)`，检查打包后的章节、双语索引和页面链接。 |

## 并行协作

以“统一权限弹窗”为例：一人维护公共弹层和组件测试，另一人整理文案分片和说明；先约定组件参数和文案键。如果两边都要改同一调用点，指定一人负责接入。

- 开始前记录 `git rev-parse --short HEAD` 和 `git status --short`，按**文件**划分负责人，包含测试和生成物。独立开发优先用各自分支和工作树。
- 共享工作树时只并行处理互不重叠的文件。共用的 `pubspec.lock` 由一人统一更新，本地化生成物仅保存在各自的 `build/`。不要在同一个 `.dart_tool/`、`build/` 或 Gradle 输出目录并发生成、测试或清理。
- 每人交付改动范围、接口变化、已跑检查和未验证项。整合者核对差异、接入调用方、统一生成资源并重跑跨模块测试。分支各自通过不等于合并后通过。
- 工作树有他人改动时，不要切分支、重置或暂存无关文件。提交和 PR 按[贡献流程](../CONTRIBUTING.md)处理。

## 构建 APK

[Android 原生托管版本](../runtime/native/README.md)使用独立的应用 ID 和构建目录，可离线更新 DSH 代码层。下面介绍默认的 Linux 版本。

默认运行时使用 [DSH 0.3.0-rc.4](https://github.com/deepseek-ai/deepseek-harness/releases/tag/dsh-v0.3.0-rc.4) 和 Node.js 24.22.3，版本和必要补丁见 [engine.json](../runtime/engine.json)。不能直接用桌面 npm 包替换 Android 运行时。构建方需保留 Android 适配，在 `dsh-app-boot.diff` 后应用[手机端补丁](../runtime/patches/android-no-desktop-cua.diff)，并在清单的 `dshPatches` 中列出。该补丁不加载桌面电脑操控，也不在迁移旧配置时自动开启它；手机操控仍由本机权限控制。

为 RC4 构建时，用仓库中的 [Bash 工具补丁](../runtime/patches/companion/dsh-tool-bash.diff) 替换原补丁集的同名文件。先保留上游参数校验和展示逻辑，再为完整工具定义接入手机端执行结果处理。完成 Android 补丁集后，依次应用上下文优化和自动记忆补丁。

选择**目标设备**的 ABI。Gradle 风味 `arm64` 对应 `arm64-v8a`，`x64` 对应 `x86_64`。仓库不分发运行时归档或生成器。向可信构建方取得与版本和 ABI 匹配的完整输入，核对校验和，按[构建脚本](../src/flutter/android/app/build.gradle.kts)放置：

```text
runtime/out/<abi>/
├── assets/runtime/
│   ├── manifest.json
│   └── 清单指定的 rootfs 归档，或 base 和 engine 两个分层归档
└── jniLibs/<abi>/
    ├── libproot.so
    ├── libproot-loader.so
    ├── libtalloc.so
    └── libandroid-shmem.so
```

合并资源前，Gradle 校验 ABI、引擎和 Node.js 版本、必要补丁、运行时版本格式、启动配置、分层元数据和归档的大小及 SHA-256。四个原生库都必须存在且非空；清单提供 `jniLibs` 时还会核验大小及摘要。这些检查验证文件与清单是否一致，不能证明清单来源可信。

先用 `make setup-flutter` 准备 Flutter 依赖，再选择以下目标。直接调用 Gradle 的 Flutter 编译任务会重新合并最新分片，不会重新解析 Pub 依赖。

ARM64 调试包：

```sh
(cd src/flutter/android && ./gradlew :app:verifyArm64DebugRuntime)
(cd src/flutter && ./build-fast.sh)
```

x64 调试包（需另备 x86_64 运行时）：

```sh
(cd src/flutter/android && ./gradlew :app:verifyX64DebugRuntime)
(cd src/flutter && flutter build apk --debug --flavor x64 --target-platform android-x64 --no-pub)
```

默认输出目录为 `src/flutter/build/app/outputs/flutter-apk/`。如需与正式版并存，可用 `(cd src/flutter && DSH_SIDE_BUILD=1 ./build-fast.sh)` 生成应用 ID 带 `.test` 后缀的测试包。并存安装不能验证升级兼容性。

## 发布前检查

1. **签名**：Debug 使用调试签名。Release 在 `src/flutter/android/key.properties` 配置 `storeFile`、`storePassword`、`keyAlias`、`keyPassword`，密钥库路径为绝对路径或相对于 `src/flutter/android/app/`。`(cd src/flutter/android && ./gradlew :app:verifyReleaseSigning)` 仅预检配置，签名仍需构建工具验证。不要提交密钥与密码。
2. **版本**：版本名来自 `pubspec.yaml` 或 `--build-name`，发布时用递增的 `--build-number`。发布标签、APK 版本和更新清单一致，文件名按[更新器规则](../src/flutter/lib/update/release.dart)命名，例如 `dsh-go-android-1.0.1-arm64.apk`。源码提交不会更新已发布的 APK。
3. **安装与升级**：分别测首次启动和覆盖安装。在旧版先选择 Frost 图标并保留桌面入口，再用相同 `applicationId` 和签名、较高版本号的 APK 覆盖安装。确认原入口仍能打开应用、会话仍在。保留 [Manifest](../src/flutter/android/app/src/main/AndroidManifest.xml) 里的 `LauncherFrost` 等别名，换图标资源不等于可以改组件名。
4. **功能回归**：修改插件或更新逻辑时，分别确认[插件页](../src/flutter/lib/ui/plugins/plugins_screen.dart)打开 DSH Discover、已安装插件能进入主页，以及标准版[更新源](../src/flutter/lib/update/update_config.dart)指向本仓库 Releases。记录设备系统、ABI 和未验证项。

## 常见问题

| 现象 | 先查什么 |
| --- | --- |
| `flutter.sdk not set` | 确认 `local.properties` 位于 `src/flutter/android/`，两个 SDK 路径都是绝对路径。 |
| 无法下载依赖 | 区分 Gradle Wrapper、Flutter 包源和 Maven 仓库。排查镜像时可在 Gradle 命令前加 `DSH_MAVEN_MIRRORS=0`，跳过默认阿里云 Maven 镜像；部分依赖仍需 JitPack。 |
| `Missing runtime manifest` 或 SHA-256 不符 | 检查目标 ABI 下的清单、归档与原生库是否来自同一次可信构建。只检查源码时无需打包，不要用空文件或其他架构的运行时替代。 |
| 找不到测试或包 | 在仓库根目录用 `make test`；单跑 Flutter 时从 `src/flutter/` 传入外部测试目录。 |
| 无法覆盖安装 | 核对应用 ID、签名证书和版本号。旧版即便使用调试签名，换密钥也不能直接覆盖。不要通过卸载来排查签名问题，避免数据丢失。 |
