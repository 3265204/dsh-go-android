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

在仓库根目录运行 `make test-dnd`，覆盖设置页、引导、任务路由、连接恢复、锁屏时的虚拟屏任务、预览、截图和操作授权。排查偶发问题时用下面的命令重复执行。每轮 Flutter 测试的随机种子加一，Android JVM 测试会强制重跑。可用日志中的种子单独复测失败轮次。

```sh
python3 test/tool/run_dnd.py --rounds 3 --seed 61
```

截图授权的回归覆盖主屏和虚拟屏。已授权的普通点击、长按、滑动直接执行，逐次确认应用只出现一张确认卡。切换应用、窗口授权失效、确认中途撤权或截图过期时，旧授权不能放行。使用 `ScreenshotConsentTest` 和 `PhoneTaskRouteTest` 检查策略与写入次数，`screenshot_permission_test.dart` 检查新旧文字识别回执。

经授权后，准备好 [ARM64 运行时](#构建-apk)，连接已解锁的 Android 14 及以上测试设备，确保 `adb` 在 `PATH` 中。多台设备用 `ANDROID_SERIAL` 指定目标。运行 `python3 test/tool/run_dnd.py --device` 会先完成电脑回归，再构建并安装独立调试包，打开测试页，结束时移除本次安装的包。检测到 `app.littlefish.android.test` 或其测试包已有安装或保留数据时会停止。

用 `python3 test/tool/run_dnd.py --device headless` 可在不打开设置页的情况下测试截图和模拟应用切换。模拟通道用 Android 的 Bundle 验证原虚拟屏复用、普通屏回退和错误回执，不连接特权服务。只测截图可用 `--device ocr`。加 `--rounds 5` 可在一次安装中重复识别五轮，每轮覆盖 16、22、42 像素三种字号。手机端用 `ImageReader` 读取合成的深浅色、横竖屏画面，检查像素排列、JPEG 解码、本地文字和位置识别。脚本用毫秒报告识别耗时，用微秒报告状态、策略、文字识别开关、方向、并发数和预览设置的中位数、P95 和最大耗时。写操作包含读回确认。仅比较同机同构建条件下的样本，调试包耗时不代表正式版帧率。脚本不会启用手机操控、申请授权、建立特权连接或截取用户屏幕。实际后台屏操作和覆盖升级仍需单独验证。

要测已安装的 DSH 后台屏，设置 `ANDROID_SERIAL`，确保手机已解锁、没有运行中的 DSH 虚拟屏，并将 `APK` 指向与已安装版本哈希相同的本机 APK。经授权后运行 `python3 -B test/tool/dnd_pages.py --apk "$APK" --orientation both --samples 4`。用 `portrait` 或 `landscape` 可只测一个方向。脚本先跑电脑回归，随后安装一套独立测试包。每次建屏前都会检查解锁和空闲状态。通过 adb 在独立虚拟屏上打开原生文字、纯画布、带底部菜单的画布、延迟绘制正文四个测试页面。它检查首次和后续读屏是否显示对应页面，再把每个方向每页一份已验证的测试画面交给同一进程做本地识别，检查英文标题、中文正文和自动附图。连续读屏的中位数和 P95 不含启动和文字识别，启动和识别耗时单列。只输出测试结果和耗时，结束后移除本次安装的测试包。不会申请或更改授权、操作主屏、控制电源或覆盖正式应用。该测试使用安装包内的后台屏服务，不验证用户的 Shizuku 授权或特定第三方应用。

在相同设备、字体和系统版本上用 `python3 -B test/tool/run_dnd.py --device benchmark` 比较 OCR 改动。每轮先运行 12 个必过用例，再为 10 条合成短文本分别生成深浅色、8 种字号的 160 张 JPEG。结果列出忽略空白后的整行完全匹配数、未匹配样本编号和识别耗时中位数、P95。耗时从 JPEG 解码完成后开始，包含必要的对比度复查。缺失或重复样本会报错，匹配率用于跨版本对比。这个模式不会打开设置页。

#### 锁屏切换应用

模拟器测试用一个名为 `dsh_lock` 的空白 Android 15 标准 AVD。使用滑动锁屏，无密码，启动时手动解锁。预装待测的 `app.littlefish.android`，确保模拟器支持该 APK 的 ABI。电脑需要 JDK 17、`ANDROID_HOME` 下的 Android 36 平台和 Build Tools 36.0.0，以及 `PATH` 中的 `adb`。将 `ANDROID_SERIAL` 设为这个模拟器的序列号，`APK` 设为已安装的 APK 路径。每次命令结束后模拟器保持锁屏，下一次运行前手动解锁。

```sh
python3 -B test/tool/dnd_virtual/run.py --apk "$APK" --orientation portrait --cycles 3
python3 -B test/tool/dnd_virtual/run.py --apk "$APK" --orientation landscape --cycles 3
```

脚本只接受指定的无凭据模拟器，核对安装包的 SHA-256 后安装三个临时计数器应用。先在主屏打开单任务应用 C 和普通应用 B，再通过已安装 APK 的后台屏服务在独立虚拟屏打开 A。模拟器锁屏后，验证 C 不会被移出主屏，B 可以在虚拟屏新建任务，并与 A 反复切换。每次核对应用身份、前后台顺序、控件计数、首帧及后续截图的尺寸和颜色，确认旧应用读屏被拒绝，主屏保持熄灭，主屏原任务 ID 和顺序保持不变。最后校验虚拟屏释放并移除本次安装的计数器应用。它不会授权、修改锁屏设置或解锁设备。该检查仅验证 Android 后台屏服务，未覆盖真实会话、设备厂商的锁屏策略或 Shizuku 连接。

加 `--tap coordinate` 会先在同一个模拟器任务里重建外观相同的测试窗口，确认旧截图的点击在输入前被拒绝，计数仍为零。再用每张新截图的回执点击按钮中心，检查计数恰好增加一次。该用例不代替默认的元素点击测试。建议在测试 AVD 上分别验证 DSH 无障碍服务开启、关闭两种情况。若系统仅重建了无障碍窗口编号，必须同时核实系统窗口、任务、应用身份、边界及完整控件树才能继续。取不到系统窗口标识时仍严格核对原编号。脚本不会修改无障碍设置，也不会重复点击来掩盖失败。

真机回归用无敏感内容的测试应用 A、B。在解锁时让同一任务于独立虚拟屏打开 A，读屏后手动锁屏。验证原任务能继续读屏和识别文字，打开 B 后再回到 A。解锁后核对操作次数、应用顺序、预览恢复和主屏窗口是否保持原位。另测用户已暂停、应用受限、需要确认、通道断开和系统未提供独立虚拟屏的情况。脚本不会锁定或解锁真机。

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

| 构建 | 中文名称 | 英文名称 | 应用 ID | 选择方式 |
| --- | --- | --- | --- | --- |
| DSH 过渡版 | DSH | DSH | `dsh.go.android` | `DSH_LEGACY_BUILD=1 DSH_SIDE_BUILD=0`，不与 Run 共用 |
| 正式版 | 小鱼同学 | Minnow | `app.littlefish.android` | `main` 分支默认，或设置 `DSH_SIDE_BUILD=0` |
| 开发测试版 | 小鱼同学 Dev | Minnow Dev | `app.littlefish.android.test` | `dev` 分支默认，或设置 `DSH_SIDE_BUILD=1` |
| 预览版 | 小鱼同学 Run | Minnow Run | `app.littlefish.android.run` | 设置 `DSH_RUN_BUILD=1`，不能同时设置 `DSH_SIDE_BUILD=1` |

各分支在 [gradle.properties](../src/flutter/android/gradle.properties) 中指定 `dsh.defaultSideBuild`。它对 Debug、Profile、Release 都生效，合并代码时保留目标分支的默认值。测试版与正式版有独立的数据和授权，不提示安装正式版更新。切换包名会安装一个新应用，只有应用 ID 和签名都相同的版本才能覆盖安装。

完整的测试包在 `src/flutter/build/app/outputs/apk/arm64/debug/app-arm64-debug.apk`。在隔离设备安装并完成首次启动后，可用 `bash test/tool/run_native_device.sh -s <设备序列号>` 运行 ARM64 设备测试。

Gradle 从 `runtime/out-native/<abi>/` 读取 `assets/runtime/{manifest.json,deps.tgz,dsh.tgz}` 和 `jniLibs/<abi>/` 中的 `libdshnode.so`、`libnode.so`、`libc++_shared.so`、`libdshfs.so`、`libdshcmd.so` 等库。它检查 ABI、ELF 架构、版本、补丁、层名、长度和 SHA-256。校验只确认文件与清单一致，构建输入仍须来自可信来源。x64 目标对应 `x86_64`、`android-x64` 和 `:app:assembleX64Debug`。

已缓存构建输入时，可给 Python 构建脚本加 `--offline`。直接调用 Gradle 的 Flutter 编译任务会重新合并本地化分片，不重新解析 Pub 依赖。

## 同仓库分两次发布

两套正式构建共用 `main` 的代码，均保留 `minSdk=26`，目标为 Android 16（`targetSdk=36`）。Gradle 按包名将版本名同步到 Manifest 和 Flutter。DSH 固定为 1.1.4，小鱼同学读取 `src/flutter/pubspec.yaml`。不要通过 `--build-name` 切换包名或发布线。两包使用同一正式签名，分别维护递增的 Android `versionCode`。

| 顺序 | 应用 | GitHub 标签 | ARM64 附件 | GitHub Latest |
| --- | --- | --- | --- | --- |
| 1 | DSH 1.1.4 | `v1.1.4` | `dsh-android-1.1.4-arm64.apk` | 是，供旧版发现覆盖更新 |
| 2 | 小鱼同学 1.0.0 | `minnow-v1.0.0` | `minnow-1.0.0-arm64.apk` | 否，保留 DSH 的升级入口 |

小鱼同学按 `minnow-vX.Y.Z` 在 GitHub 正式发布列表中查找匹配的附件。后续小鱼同学版本也不设为 Latest。若附加 `update.json`，版本、标签、构建号和附件须对应当次发布。旧版 `v1.0.0` 保留原样。合并代码和 CI 测试均不会发布正式 APK。

在测试设备上先用旧版创建会话和附件，覆盖至 1.1.4，检查旧数据与图标。按[迁移步骤](../README.md#从-dsh-迁移)先测同签名一键直传，确认首次启动和回到前台都会自动接收，普通启动不会导入。核对文件数、一次性读取、过期后重新导出和旧引擎自动恢复。再测另存 ZIP、无旧包时选择备份、取消、重试、空间不足、损坏文件、已有数据保护和旧版目录选择。分别验证两包的更新检查、旧包可用、新包重启后可继续旧会话并打开附件。另测新旧系统的通知授权、锁屏、存储、助理返回和终端命令。

## 发布前检查

1. **签名**：Debug 使用调试签名。Release 在 `src/flutter/android/key.properties` 配置 `storeFile`、`storePassword`、`keyAlias`、`keyPassword`，密钥库路径为绝对路径或相对于 `src/flutter/android/app/`。`(cd src/flutter/android && ./gradlew :app:verifyReleaseSigning)` 仅预检配置，签名仍需构建工具验证。不要提交密钥与密码。
2. **版本**：按上表核对版本、标签和资产，发布时用递增的 `--build-number`。核对[更新器规则](../src/flutter/lib/update/release.dart)，确认旧版能看到过渡包，小鱼同学只能收到对应新包。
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
