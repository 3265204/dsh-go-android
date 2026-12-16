# DSH Go Flutter 应用

本目录包含 Flutter 界面、Android 工程胶水和随包资源。Kotlin 原生源码位于仓库根目录的 `kotlin/`，通过 `flutter/android/app/build.gradle.kts` 的 `sourceSets` 接入。

## 目录与清理

以下路径相对于仓库根目录。构建输入和构建缓存要分开看，尤其是被 Git 忽略的本机文件。

| 用途 | 目录 | 处理方式 |
| --- | --- | --- |
| 应用源码 | `flutter/lib/`、`flutter/android/`、`kotlin/`、`packages/dsh_client/` | 保留。Android 工程和 Kotlin 源码通过 Gradle 关联，不能只复制 Flutter 目录。|
| 随包资源 | `flutter/assets/`、`flutter/shaders/` | 保留。`whale/` 是对话活动指示器，`islands/` 用于插件页面。|
| 本机引擎 | `runtime/out/` | 内置引擎的打包输入，单独备份。当前工作树没有重建脚本，Flutter 清理后也不会生成它。|
| 可选启动方式 | `runtime/out-tawcroot/` | 仅 tawcroot 需要；保留现有二进制，避免丢失该启动方式。|
| 开发维护 | `flutter/tool/`、`flutter/test/`、`.agents/skills/` | 分别用于本地化生成、回归测试和开发辅助，不是运行时缓存。|
| 可重建产物 | `flutter/build/`、`flutter/android/build/` | 前者包含 APK、混淆映射和调试符号，先归档需要的版本；后者包含 Gradle 报告。|
| 本地缓存 | `flutter/.dart_tool/`、`packages/dsh_client/.dart_tool/`、`flutter/android/.gradle/`、`flutter/android/.kotlin/` | 可重建；删除后需重新解析依赖或编译。保留 `flutter/android/gradle/`，它是 Gradle Wrapper 配置。|

需要释放空间时，先备份交付物，再在 `flutter/` 运行 `flutter clean` 和 `flutter pub get`。只想清理中间产物时，保留 `build/app/outputs/`。不要在仓库根目录批量删除 Git 忽略项。

## 常用检查

```sh
export PATH=/home/admin/AI/cache/flutter-psync/bin:$PATH
export PUB_CACHE=/home/admin/AI/cache/pub-cache
flutter analyze --no-pub
flutter test --no-pub test/settings
dart format --output=none --set-exit-if-changed lib/ui/settings test/settings

python3 tool/l10n_merge.py --check
```

## 构建与迭代

- 日常看界面改动用调试包，速度快得多：`./build-fast.sh`，或接上手机后运行 `flutter run --debug --flavor arm64 --target-platform android-arm64 --no-pub` 使用热重载。
- 最终交付再构建 Release：`flutter build apk --release --flavor arm64 --target-platform android-arm64 --no-pub`。Release 每次都会重新做完整的 Dart AOT 编译，耗时约两分钟，属于正常现象，不适合作为频繁改界面的反馈循环。
- 只改 Dart 代码时，先用 `flutter analyze --no-pub` 和对应 `flutter test` 验证，确认后再打一次包安装到手机，避免每一步都等待 Release 重打包。

Android Kotlin 编译检查：

```sh
export JAVA_HOME=/home/admin/AI/cache/toolchain/jdk17
export ANDROID_HOME=/home/admin/AI/cache/toolchain/android-sdk
export GRADLE_USER_HOME=/home/admin/AI/cache/toolchain/gradle-home
cd android && ./gradlew :app:compileX64DebugKotlin
```

界面文案只修改 `lib/l10n/parts/*.arb`，修改后运行 `python3 tool/l10n_merge.py` 重新生成 `lib/l10n/gen/`。
