# 开发文档

| 要做什么 | 从这里开始 |
| --- | --- |
| 在新电脑上开发、跑测试、打出调试包 | [开发环境与验证](development.md) |
| 查功能归属、跟踪启动和聊天调用链 | [项目架构](architecture.md) |
| 修改中英文提示、通知和权限说明 | [本地化](i18n.md) |

修改前读 [工程约定](../AGENTS.md)。用 [贡献说明](../CONTRIBUTING.md) 查看当前提交与反馈约定，使用遇到的问题可先看[内置用户指南](../src/flutter/assets/skills/dsh-go-guide/README.md)。

## English quick start

Production code is under `src/`, and tests are under `test/`. See the [English project README](../README.en.md) for toolchain setup. From the repository root, run `make test` for both test suites or `make i18n-check` to validate localization without Flutter or Android SDKs. The detailed guides above are in Chinese.
