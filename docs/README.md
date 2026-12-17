# 开发文档

第一次参与开发，先[配置工具链并跑一次检查](development.md)，再根据要改的功能定位源码和测试。只改文档或核对翻译不需要安装 Android SDK。

| 我想… | 入口 |
| --- | --- |
| 找到启动、对话、插件和手机操控的代码 | [架构与调用链](architecture.md) |
| 单独跑一组测试，或排查依赖问题 | [按改动选择检查](development.md#运行检查) · [常见问题](development.md#常见问题) |
| 修改弹窗、设置页或过渡动画 | [界面约定](../AGENTS.md#界面与文案) · [弹层与动效](../.agents/skills/flutter-motion/SKILL.md) |
| 修改中英文文案、通知和权限说明 | [本地化](i18n.md) |
| 在手机上测试，检查签名和覆盖升级 | [构建 APK](development.md#构建-apk) · [发布前检查](development.md#发布前检查) |
| 拆分多人任务，避免相互覆盖 | [并行协作](development.md#并行协作) |
| 提交改动或报告问题 | [贡献指南](../CONTRIBUTING.md) · [安全报告](../SECURITY.md) |
| 让编程助手审查改动、整理 PR | [项目技能索引](../.agents/README.md) |

项目技能位于 `.agents/skills/`，只用于开发。随安装包交给 DSH 引擎的技能位于 [src/flutter/assets/skills](../src/flutter/assets/skills/)，修改它们会影响应用运行。不要混用两个目录。

English: [Set up the toolchain](../README.en.md#develop-from-source) · [Run checks and open a PR](../CONTRIBUTING.en.md)
