# 小鱼同学

[English](README.en.md) · [下载小鱼同学](https://dsh-android-community.github.io/) · [全部版本](https://github.com/DSH-Android-Community/dsh-android/releases) · [开发文档](docs/README.md) · [参与贡献](CONTRIBUTING.md)

这是 [DeepSeek Harness（DSH）](https://github.com/deepseek-ai/deepseek-harness) 的非官方 Android 客户端。你可以在手机上管理对话和工作区、切换模型、使用 DSH 插件，也可以按需授权 AI 操作手机。

**本机由 Android 原生 Node.js 运行 DSH。** 应用在设备上管理对话和工作区，使用云端模型时，请求会发给你选择的服务。远程主机可提供额外工具。

小鱼同学已更换 Android 应用 ID。两个分支的默认构建可以同时安装，数据和权限各自独立。

| 分支 | 中文名称 | 英文名称 | 应用 ID |
| --- | --- | --- | --- |
| `main` | 小鱼同学 | Minnow | `app.littlefish.android` |
| `dev` | 小鱼同学 Dev | Minnow Dev | `app.littlefish.android.test` |

## 从 DSH 迁移

首次使用可直接[下载小鱼同学](https://dsh-android-community.github.io/)。GitHub Latest 保留给 DSH 1.1.4，方便旧版检测到覆盖更新。

[从 DSH 一键迁移](https://dsh-android-community.github.io/start.html#upgrade)前，**先备份重要数据，保留原应用，不要清除数据。**

1. 将原来的 DSH（`dsh.go.android`）覆盖升级到 [DSH 1.1.4](https://github.com/DSH-Android-Community/dsh-android/releases/tag/v1.1.4)，再并排安装[小鱼同学 1.0.0](https://github.com/DSH-Android-Community/dsh-android/releases/tag/minnow-v1.0.0)。**先别安装小鱼同学的本机引擎。**
2. 停止编辑文件，在 DSH 的「设置」首页点**一键迁移到小鱼同学**。DSH 会暂停正在运行的引擎，完成快照后恢复引擎，自动打开小鱼同学并导入数据。全程无需选文件或打开维护模式。
3. 小鱼同学显示「已导入」和文件数后，按首次使用引导安装引擎，检查会话、附件和工作区。直传要求两款应用签名一致，临时副本 30 分钟内有效，首次打开即移除。若启动失败可在小鱼同学首次安装引擎前点「导入 DSH 数据 → 接收并导入」。已过期或导入失败可从 DSH 重新迁移。

**换手机或留备份**时，在 DSH「设置」选「另存为 ZIP 文件」，在新机的「导入 DSH 数据」里选「选择 ZIP 文件」。ZIP 未加密，请妥善保管，只导入自己信任的备份。导入不会覆盖小鱼同学已有的数据。

迁移范围包括本地会话、附件、默认工作区、普通技能、个人指令和部分界面配置。外部目录、符号链接、部分特殊文件名和手机操控学习记录需另行处理。请重新登录、配置模型密钥和插件，并按需授权。

## 安装与使用

1. 从[官网](https://dsh-android-community.github.io/)下载小鱼同学，支持 Android 8.0（API 26）及以上的 ARM64 设备。在 [Releases](https://github.com/DSH-Android-Community/dsh-android/releases) 下载时，请选择文件名以 `minnow-` 开头的 APK。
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
