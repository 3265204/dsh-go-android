# 小鱼同学

[English](README.en.md) · [下载安装包](https://github.com/DSH-Android-Community/dsh-android/releases) · [开发文档](docs/README.md) · [参与贡献](CONTRIBUTING.md)

这是 [DeepSeek Harness（DSH）](https://github.com/deepseek-ai/deepseek-harness) 的非官方 Android 客户端。你可以在手机上管理对话和工作区、切换模型、使用 DSH 插件，也可以按需授权 AI 操作手机。

**本机由 Android 原生 Node.js 运行 DSH。** 应用在设备上管理对话和工作区，使用云端模型时，请求会发给你选择的服务。远程主机可提供额外工具。

小鱼同学已更换 Android 应用 ID。两个分支的默认构建可以同时安装，数据和权限各自独立。

| 分支 | 中文名称 | 英文名称 | 应用 ID |
| --- | --- | --- | --- |
| `main` | 小鱼同学 | Minnow | `app.littlefish.android` |
| `dev` | 小鱼同学 Dev | Minnow Dev | `app.littlefish.android.test` |

**从旧包名切换时，请先保留旧应用。** Android 会将新包名的 APK 作为独立应用安装。旧应用的会话、工作区、设置和权限不会自动迁移。请先在旧应用中导出重要对话，备份需要的[工作区文件](src/flutter/assets/skills/dsh-go-guide/zh-03-engine-hosts.md)，确认数据已保存后再考虑卸载。

## 安装与使用

1. 在 [Releases](https://github.com/DSH-Android-Community/dsh-android/releases) 选择与设备匹配的 APK。最低系统版本为 Android 8.0（API 26），大多数手机选 `arm64`。只下载发布页实际提供的架构。
2. 首次打开时按引导初始化引擎，配置[模型与渠道](src/flutter/assets/skills/dsh-go-guide/zh-02-models.md)。需要跨应用操作时，再查看[手机操控与权限](src/flutter/assets/skills/dsh-go-guide/zh-04-phone-control.md)。
3. 包名和签名相同的后续版本可以覆盖安装。若系统提示签名冲突，先核对来源和签名，不要卸载清数据。其他问题见[常见问题](src/flutter/assets/skills/dsh-go-guide/zh-11-faq.md)。

## 从源码开发

[配置 Flutter、Android SDK 和 JDK 17](docs/development.md) 后，在仓库根目录运行：

```sh
make analyze-flutter
make test
```

新克隆或执行 `flutter clean` 后，可单独运行 `make setup-flutter` 生成本地化并初始化 Flutter 依赖。只检查中英文资源时，安装 Python 3 和 Make 后运行 `make i18n-check` 即可。Flutter 和 JVM 单测可独立运行。[构建 APK](docs/development.md#构建-apk) 前先用 [原生运行时构建脚本](runtime/native/README.md) 生成目标架构的 Node 库和两层 JS 归档。

[架构与源码入口](docs/architecture.md) · [本地化](docs/i18n.md) · [提交 PR](CONTRIBUTING.md) · [私密报告安全问题](SECURITY.md)

## 来源与许可

本仓库自 2026 年 12 月起在 [ccch1mneyyy/dsh-Go](https://github.com/ccch1mneyyy/dsh-Go) 基础上精简并重构，仅维护 Android 版本。原项目版权归原作者及贡献者所有。

主体代码按 [AGPL-3.0](LICENSE) 发布。第三方组件遵循[各自许可](THIRD_PARTY_NOTICES.md)。上游 DSH Go 的名称和品牌图形不在 AGPL 授权范围内，发布修改版请使用自己的名称和[素材](ASSETS.md)。
