# 参与贡献

[English](CONTRIBUTING.en.md) · [开发环境与验证](docs/development.md) · [架构](docs/architecture.md)

欢迎提交修复、功能、翻译、测试和文档 PR。小改动可以直接提 PR。涉及协议、权限、数据迁移或大范围重构时，建议先在 [Issues](https://github.com/DSH-Android-Community/dsh-go-android/issues) 说明使用场景和方案，避免重复工作。安全问题请[私密报告](SECURITY.md)。

## 从分支到 PR

1. 从本仓库最新的 `main` 创建主题分支。没有写权限时先 fork，把主题分支推到自己的 fork，PR 目标选 `DSH-Android-Community/dsh-go-android:main`，不要误选上游原项目。
2. 一个 PR 解决一个问题。修复缺陷时，优先补一个能在修改前复现、修改后通过的测试。避免夹带格式化、无关重命名或依赖升级。
3. 按下表验证，检查 `git status --short` 和 `git diff --cached`。只暂存相关文件，排除密钥、本机 SDK 配置、运行时归档、构建缓存和真实用户数据。
4. 提交标题用 `type: 中文摘要`，例如 `fix: 修复横屏下弹窗按钮被键盘遮挡的问题`。把分支推送到自己的远端，在 GitHub 创建 PR；尚需讨论的方案可先开草稿。
5. 针对评审意见说明取舍，更新同一分支后重新跑受影响的检查。若不同意某个建议，请给出场景、测试或实现依据。

## 常用检查

从仓库根目录运行。首次开发先按[环境说明](docs/development.md)安装依赖。

| 改动 | 需要核对 |
| --- | --- |
| 文档、项目技能 | `git diff --check`；检查相对链接、示例路径、技能元数据和命令。 |
| 页面、状态、客户端协议 | `make analyze-flutter` 和 `make test-flutter`。界面改动附脱敏前后对比，覆盖横竖屏、深浅色和大字号。 |
| Android、平台通道 | `make test-android`；涉及通道还要测 Flutter 端。权限、安装和后台屏需注明真机验证情况。 |
| 翻译、资源 | 修改 Flutter 分片后运行 `make i18n` 与 `make test-i18n`。提交源分片，不提交生成物。见[本地化指南](docs/i18n.md)。 |
| 跨模块 | `make test` 汇总本地化、Flutter 和 Android JVM 测试。涉及安装与升级时，另做[发布前检查](docs/development.md#发布前检查)。 |

## PR 正文示例结构

- **问题与预期**：如何复现，原来的结果是什么，用户应看到什么。有关联 Issue 时附链接。
- **改动与边界**：哪些行为改变了，哪些有意保持不变，是否影响已有数据和权限。
- **验证与限制**：列出实际执行的命令、结果及测试设备。未运行的检查写明原因，不把模拟测试写成真机结果。
