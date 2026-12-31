# DSH for Android 的 Flutter 应用

本目录包含 Flutter 界面、Android 工程胶水和随包资源。Kotlin 原生源码位于同级的 `src/kotlin/`，通过 `src/flutter/android/app/build.gradle.kts` 的 `sourceSets` 接入。

## 目录与清理

以下路径相对于仓库根目录。构建输入和构建缓存要分开看，尤其是被 Git 忽略的本机文件。

| 用途 | 目录 | 处理方式 |
| --- | --- | --- |
| 应用源码 | `src/flutter/lib/`、`src/flutter/android/`、`src/kotlin/`、`src/packages/dsh_client/` | 保留。Android 工程和 Kotlin 源码通过 Gradle 关联，不能只复制 Flutter 目录。|
| 随包资源 | `src/flutter/assets/`、`src/flutter/shaders/` | 保留。`brand/` 存放鲸鱼图标母版，`islands/` 用于插件页面。|
| 本机引擎 | `runtime/native/`、`runtime/out-native/` | [构建脚本](../../runtime/native/README.md)生成目标 ABI 的 Node 库、JS 层和清单。Flutter 清理后可复用。 |
| 开发维护 | `src/flutter/tool/`、`test/flutter/`、`.agents/skills/` | 分别用于本地化生成、Flutter 回归测试和开发辅助，不是运行时缓存。|
| Android 测试 | `test/android/java/` | Gradle 将该目录注册为 JVM 测试源码。|
| 可重建产物 | `src/flutter/build/`、`src/flutter/android/build/` | 前者含本地化生成物、APK、混淆映射和调试符号；后者含 Gradle 报告。清理前先归档需要的交付物。|
| 本地缓存 | `src/flutter/.dart_tool/`、`src/packages/dsh_client/.dart_tool/`、`src/flutter/android/.gradle/`、`src/flutter/android/.kotlin/` | 可重建；删除后需重新解析依赖或编译。保留 `src/flutter/android/gradle/`，它是 Gradle Wrapper 配置。|

需要释放空间时，先备份交付物，再在 `src/flutter/` 运行 `flutter clean`，再从仓库根目录运行 `make setup-flutter`。只想清理中间产物时，保留 `build/app/outputs/`。不要在仓库根目录批量删除 Git 忽略项。

## 常用检查

在仓库根目录运行 `make test` 执行全部 Flutter 和 JVM 测试。以下示例从仓库根目录开始，针对设置页运行 Flutter 测试。

```sh
make analyze-flutter
cd src/flutter
flutter test --no-pub ../../test/flutter/settings
dart format --output=none --set-exit-if-changed lib/ui/settings ../../test/flutter/settings

python3 tool/l10n_merge.py --check
```

## 构建与迭代

- 在仓库根目录运行 `make setup-flutter` 和 `python3 runtime/native/build.py arm64-v8a`，然后进入 `src/flutter`，用 `flutter run` 或 `flutter build`。
- 日常看界面改动用调试包，速度快得多：`./build-fast.sh`，或接上手机后运行 `flutter run --debug --flavor arm64 --target-platform android-arm64 --no-pub` 使用热重载。
- 最终交付再构建 Release：`flutter build apk --release --flavor arm64 --target-platform android-arm64 --no-pub`。Release 每次都会重新做完整的 Dart AOT 编译，耗时约两分钟，属于正常现象，不适合作为频繁改界面的反馈循环。
- 只改 Dart 代码时，先用 `flutter analyze --no-pub` 和对应 `flutter test` 验证，确认后再打一次包安装到手机，避免每一步都等待 Release 重打包。

Android Kotlin 编译检查：

```sh
cd android && ./gradlew -Ptarget-platform=android-arm64 :app:compileArm64DebugKotlin
```

界面文案按语言、功能和主题维护，例如 `lib/l10n/zh/chat/goals.arb` 和 `lib/l10n/en/chat/goals.arb`。修改对应的中英文文件后，在本目录运行 `python3 tool/l10n_merge.py`，不要手改或提交 `build/l10n/` 的生成文件。详见[本地化指南](../../docs/i18n.md)。
