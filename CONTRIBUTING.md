# 参与贡献

[English](CONTRIBUTING.en.md) · [项目首页](README.md)

## 暂不接受外部 Pull Request

本仓库目前不接受外部 Pull Request。功能建议、改进想法和问题反馈请通过 [Issues](https://github.com/3265204/dsh-go-android/issues/new/choose) 提交，写清使用场景和期望行为。

## 开发环境

- Flutter 与 Dart 使用仓库当前锁定的版本。
- Android 使用 JDK 17 与 Android SDK。
- 运行时输出位于 `runtime/`，Dart 客户端协议位于 `packages/dsh_client/`。
- Kotlin 源码只放在 `kotlin/`，包根为 `dsh.app`，由 Gradle `sourceSets` 接入。

## 修改约定

- 修改前阅读 [AGENTS.md](AGENTS.md)，遵守 FL/KT 分离、Material You 视觉和已删除功能不再恢复的约定。
- 不重新引入 `dsh_remote`、`dartssh2` 或远程协议实现；远程连接与执行主机归插件层。
- 修改 `flutter/lib/l10n/parts/*.arb` 后运行 `python3 flutter/tool/l10n_merge.py`，不要手改 `flutter/lib/l10n/gen/`。
- 删除功能时同步删除资源、依赖、原生通道、Manifest 组件与文档入口，不保留兼容占位。
- 不提交密钥、个人配置、真实对话、设备序列号或构建缓存。

## 常用检查

```bash
export PATH=/home/admin/AI/cache/flutter-psync/bin:$PATH
export PUB_CACHE=/home/admin/AI/cache/pub-cache
cd flutter && flutter analyze --no-pub

export JAVA_HOME=/home/admin/AI/cache/toolchain/jdk17
export ANDROID_HOME=/home/admin/AI/cache/toolchain/android-sdk
export GRADLE_USER_HOME=/home/admin/AI/cache/toolchain/gradle-home
cd flutter/android && ./gradlew :app:compileX64DebugKotlin

python3 flutter/tool/l10n_merge.py --check
```

除非明确要求，不执行 `git commit`、`git push`，不构建 APK。
