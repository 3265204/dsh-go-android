# 开发环境与验证

以下命令从仓库根目录运行，适用于 macOS 和 Linux。Android Studio 打开 `src/flutter/android` 可查看原生工程；Flutter 工程入口是 `src/flutter`。需要同时保留 `src/kotlin`、`src/packages` 和仓库根目录的 `test`，不要单独复制 Flutter 子目录。

## 1. 配置环境

1. 将 Flutter 加到 `PATH`，用 `flutter --version` 核对版本。当前依赖要求 Flutter ≥ 3.47.0，Dart ≥ 3.13.4；以 [pubspec.yaml](../src/flutter/pubspec.yaml) 和 [pubspec.lock](../src/flutter/pubspec.lock) 为准。
2. 使用 JDK 17，设置 `JAVA_HOME`。应用的 Kotlin 和 Java 目标版本均为 17。仓库自带 Gradle Wrapper，无需安装系统 Gradle；首次运行会下载并校验 Gradle 9.3.1。
3. 用 Android Studio SDK Manager 安装平台、构建工具及 NDK；Android 工程的 `compileSdk`、`ndkVersion` 由所用 Flutter SDK 提供。设置 `ANDROID_HOME`，用 `flutter doctor -v` 检查环境。编辑本机的 `src/flutter/android/local.properties`，写入绝对路径：

```properties
flutter.sdk=/absolute/path/to/flutter
sdk.dir=/absolute/path/to/android/sdk
```

4. 准备 Python 3 和 Make，供资源检查和仓库命令使用。

## 2. 运行检查

没有运行时或发布密钥，也能检查源码：

```sh
(cd src/flutter && flutter pub get && flutter analyze --no-pub)
make test
make i18n-check
(cd src/flutter/android && ./gradlew :app:compileArm64DebugKotlin :app:compileX64DebugKotlin)
```

| 只改了… | 最短检查 |
| --- | --- |
| Flutter 页面 | `make test-flutter`；也可 `(cd src/flutter && flutter test ../../test/flutter/settings)` 只跑设置相关测试。 |
| Kotlin 或平台通道 | `make test-android` 跑 JVM 测试；通道改动还要测 Dart 对端。 |
| 中英文文案 | `make i18n` 重新生成 Flutter 代码（Flutter ARB 有改动时），`make i18n-check` 检查两端资源。见[本地化](i18n.md)。 |

Flutter 测试不在 Flutter 工程自己的 `test/`，运行时显式传入 `../../test/flutter`。源码分析在 `src/flutter/` 跑；直接分析外置测试目录可能找不到包，应用测试入口会为这些文件加载正确的依赖。

## 3. 真机调试与打包

- ABI 由**目标设备**决定，而不是开发电脑的 CPU。Gradle 的 `arm64` 对应 `arm64-v8a`，`x64` 对应 `x86_64`。
- 从可信的构建方取得匹配版本和 ABI 的运行时，按[仓库首页的运行时布局](../README.md#验证)放到 `runtime/out/<abi>/`。这个仓库不含运行时生成器；不要拿另一架构的文件代替，也不要用空归档绕过检查。
- ARM64 调试包示例（已完成依赖解析，且本机有运行时）：

```sh
(cd src/flutter/android && ./gradlew :app:verifyArm64DebugRuntime)
(cd src/flutter && ./build-fast.sh)
```

  默认产物在 `src/flutter/build/app/outputs/flutter-apk/`。发布包还需要保留既有签名，见[发布前检查](../README.md#发布前)。不要把 `local.properties`、`key.properties`、密钥库或带敏感信息的诊断日志提交到仓库。

## 常见问题

| 现象 | 先查什么 |
| --- | --- |
| `flutter.sdk not set` 或找不到 SDK | 检查 `src/flutter/android/local.properties` 是否在正确位置，`flutter.sdk`、`sdk.dir` 是否为真实绝对路径。 |
| Wrapper 或依赖无法下载 | 先区分 Wrapper 地址、Flutter 包源与 Gradle 仓库。Gradle 默认启用阿里云 Maven 镜像；需排查镜像时，可给 Gradle 命令加 `DSH_MAVEN_MIRRORS=0`，使用其配置的官方仓库及项目所需的 JitPack。 |
| `Missing runtime manifest` 或 SHA-256 不符 | 检查目标 ABI 下的清单、归档与原生库，确保来自同一个可信构建。只编译源码时用上面的 Kotlin 编译任务，不要调用会合并资源的打包任务。 |
| 提示找不到测试或依赖包 | 根目录用 `make test`；手动跑 Flutter 时，从 `src/flutter` 传入外置测试目录。 |
| 无法覆盖安装 | 检查已有安装的应用 ID 和签名证书。不同签名不能直接覆盖；不要用卸载代替签名排查，避免丢失数据。 |
