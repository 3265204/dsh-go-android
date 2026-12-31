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

[Android CI](../.github/workflows/ci.yml) 在发往 `main` 的 PR 和推送至 `main` 时执行。除上述测试外，还会构建原生 ARM64 运行时、执行归档内模块测试、生成并检查隔离测试 APK。手动运行可下载 APK 与 SHA256SUMS，保留 5 天。工作流只需读取代码，不使用发布签名或手机凭据。设备交互另按[运行时说明](../runtime/native/README.md)在 ARM64 设备上验证。

| 改动 | 快速验证 |
| --- | --- |
| Flutter 设置页 | 完成初始化后运行 `(cd src/flutter && flutter test --no-pub ../../test/flutter/settings)`；全量用 `make test-flutter`。测试位于工程外，不能省略路径。 |
| 客户端通信 | `(cd src/packages/dsh_client && dart pub get && dart analyze)`，再运行受影响的 Flutter 会话和连接测试。 |
| Kotlin 或平台通道 | `make test-android` 对应 `:app:testArm64DebugUnitTest`，在开发机执行，不是模拟器测试。通道变更还要验证 Dart 对端。 |
| 翻译 | `make i18n-check` 只读校验；`make test-i18n` 加跑校验器测试。修改 Flutter 分片后先执行 `make i18n`，见[本地化](i18n.md)。 |
| 应用内用户指南 | 完成初始化后运行 `(cd src/flutter && flutter test --no-pub ../../test/flutter/guide_bundle_test.dart)`，检查打包后的章节、双语索引和页面链接。 |

### 不打扰模式和截图回归

在仓库根目录运行 `make test-dnd`，覆盖设置页、引导、任务路由、连接恢复、熄屏暂停、预览和截图。排查偶发问题时用下面的命令重复执行。每轮 Flutter 测试的随机种子加一，Android JVM 测试会强制重跑。可用日志中的种子单独复测失败轮次。

```sh
python3 test/tool/run_dnd.py --rounds 3 --seed 61
```

经授权后，准备好 [ARM64 运行时](#构建-apk)，连接已解锁的 Android 14 及以上测试设备，确保 `adb` 在 `PATH` 中。多台设备用 `ANDROID_SERIAL` 指定目标。运行 `python3 test/tool/run_dnd.py --device` 会先完成电脑回归，再构建并安装独立调试包，打开测试页，结束时移除本次安装的包。检测到 `dsh.go.android.test` 或其测试包已有安装或保留数据时会停止。

只测截图可用 `python3 test/tool/run_dnd.py --device ocr`，不会打开设置页。加 `--rounds 5` 可在一次安装中重复识别五轮，每轮覆盖 16、22、42 像素三种字号。手机端用 `ImageReader` 读取合成的深浅色、横竖屏画面，检查像素排列、JPEG 解码、本地文字和位置识别。脚本用毫秒报告识别耗时，用微秒报告状态、策略、熄屏暂停、方向、并发数和预览设置的中位数、P95 和最大耗时。写操作包含读回确认。仅比较同机同构建条件下的样本，调试包耗时不代表正式版帧率。脚本不会启用手机操控、申请授权、建立特权连接或截取用户屏幕。实际后台屏操作和覆盖升级仍需单独验证。

## 并行协作

以“统一权限弹窗”为例：一人维护公共弹层和组件测试，另一人整理文案分片和说明；先约定组件参数和文案键。如果两边都要改同一调用点，指定一人负责接入。

- 开始前记录 `git rev-parse --short HEAD` 和 `git status --short`，按**文件**划分负责人，包含测试和生成物。独立开发优先用各自分支和工作树。
- 共享工作树时只并行处理互不重叠的文件。共用的 `pubspec.lock` 由一人统一更新，本地化生成物仅保存在各自的 `build/`。不要在同一个 `.dart_tool/`、`build/` 或 Gradle 输出目录并发生成、测试或清理。
- 每人交付改动范围、接口变化、已跑检查和未验证项。整合者核对差异、接入调用方、统一生成资源并重跑跨模块测试。分支各自通过不等于合并后通过。
- 工作树有他人改动时，不要切分支、重置或暂存无关文件。提交和 PR 按[贡献流程](../CONTRIBUTING.md)处理。

## 构建 APK

[Android 原生 Node 运行时](../runtime/native/README.md)使用 [DSH 0.4.0-rc.2](../runtime/engine.json) 和 [nodejs-mobile 24.24.0-0](../runtime/native/engine.json)。在 Linux x86_64 构建机安装 Python 3.11 及以上、Git、curl、Node.js 24、npm、GNU Make、GCC、patch 和 Android NDK。以下命令生成 ARM64 运行时，并构建与正式版并存的调试包。

```sh
export ANDROID_NDK_HOME="$ANDROID_HOME/ndk/28.2.13676358"
make setup-flutter
python3 runtime/native/build.py arm64-v8a
python3 -B -m unittest discover -s test/tool -p test_native_runtime.py
(cd src/flutter/android && DSH_SIDE_BUILD=1 ./gradlew -Ptarget-platform=android-arm64 :app:verifyArm64DebugRuntime :app:assembleArm64Debug)
python3 test/tool/verify_native_apk.py src/flutter/build/app/outputs/apk/arm64/debug/app-arm64-debug.apk
```

默认应用 ID 是 `dsh.go.android`。`DSH_SIDE_BUILD=1` 使用 `dsh.go.android.test`，不与正式版共享数据。完整的测试包在 `src/flutter/build/app/outputs/apk/arm64/debug/app-arm64-debug.apk`。在隔离设备安装并完成首次启动后，可用 `bash test/tool/run_native_device.sh -s <设备序列号>` 运行 ARM64 设备测试。验证旧版升级时，用相同应用 ID 和签名的两个版本做覆盖安装。

Gradle 从 `runtime/out-native/<abi>/` 读取 `assets/runtime/{manifest.json,deps.tgz,dsh.tgz}` 和 `jniLibs/<abi>/` 中的 `libdshnode.so`、`libnode.so`、`libc++_shared.so`、`libdshfs.so`。它检查 ABI、ELF 架构、版本、补丁、层名、长度和 SHA-256。校验只确认文件与清单一致，构建输入仍须来自可信来源。x64 目标对应 `x86_64`、`android-x64` 和 `:app:assembleX64Debug`。

已缓存构建输入时，可给 Python 构建脚本加 `--offline`。直接调用 Gradle 的 Flutter 编译任务会重新合并本地化分片，不重新解析 Pub 依赖。

## 发布前检查

1. **签名**：Debug 使用调试签名。Release 在 `src/flutter/android/key.properties` 配置 `storeFile`、`storePassword`、`keyAlias`、`keyPassword`，密钥库路径为绝对路径或相对于 `src/flutter/android/app/`。`(cd src/flutter/android && ./gradlew :app:verifyReleaseSigning)` 仅预检配置，签名仍需构建工具验证。不要提交密钥与密码。
2. **版本**：版本名来自 `pubspec.yaml` 或 `--build-name`，发布时用递增的 `--build-number`。发布标签、APK 版本和更新清单一致，文件名按[更新器规则](../src/flutter/lib/update/release.dart)命名，例如 `dsh-android-1.1.2-arm64.apk`。源码提交不会更新已发布的 APK。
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
