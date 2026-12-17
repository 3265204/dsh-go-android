# dsh-Go 仓库红线
真源为当前目标分支的 AGENTS.md、CONTRIBUTING.md 全文；本表非穷举。严重度属本技能政策，仓库文本仅定义义务。

## 1. 源码与生成物分离｜❌
只改真源，不手改生成物：`src/flutter/build/`、`.dart_tool/`、l10n 生成结果、`replay_viewer.g.dart`。改 `src/flutter/lib/l10n/parts/*_zh.arb` / `*_en.arb` 后跑 `python3 src/flutter/tool/l10n_merge.py`；改 `src/flutter/assets/skills/dsh-go-guide/` 后跑 `(cd src/flutter && flutter test ../../test/flutter/guide_bundle_test.dart)`。生成物与输入不一致即阻断。

## 2. 运行时输入校验｜❌
运行时不是仓库内的源码。变更安装、启动或打包时，核对 runtime/out/<abi>/ 的版本、ABI、清单和校验和；不要用另一个架构代替。

## 3. 桥接协议只有一个真源｜❌
App 端通过 src/packages/dsh_client 使用 DSH 协议。修改请求、响应或错误码时同步验证客户端和目标引擎，不另立重复协议。

## 4. 危险操作以主机回答为准｜❌
删除会话、权限、凭据这类操作：能力/失败以主机/引擎实际回答为准，不用本地推断冒充；失败给稳定错误码，不静默吞。能力未知不得当作"不支持"。

## 5. 状态所有者唯一｜⚠️/❌
Riverpod provider 的 autoDispose 生命周期、mux generation、连接对象归属清晰；异步回调不复活已销毁状态；切主机/换连接时旧对象必须退休。

## 6. 双语文案同步｜⚠️
`src/flutter/lib/l10n/parts/*_zh.arb` 与 `*_en.arb` 同步；`README`、`CONTRIBUTING`、`SECURITY` 中英两版同步；语义等价而非逐字翻译。

## 7. 凭据与隐私｜❌
不记录/回显/持久化完整 API key、token、cookie、登录态；诊断包与日志外发前人工检查；自动打码不是保证。

## 8. Git 安全｜❌
只暂存明确路径，不用 `git add .`/`-A`；不 stash 藏他人改动；不 force push main 或重写共享历史，除非用户明确要求；重写后必须重建受影响的分支与 PR；未经要求不 commit/push/tag/release。

## 9. 构建与真机契约｜⚠️/❌
APK 构建按 `docs/development.md`；Flutter widget 测试需要对应架构引擎；手机操控/PRoot/直接启动/更新安装改动须真机验证，桌面结果不能替代。声称跑过不存在的命令即阻断。

## 10. 范围与文档纪律｜⚠️/❌
一 PR 一主题；不夹带无关格式化、依赖升级、上游同步树、本地配置；严禁提交无主过程 `.md`（单补丁 `docs/maintenance/` 合同、进度日记、波次笔记、`docs/_wip/`）或删掉仍在使用的验证。越界到不可可靠审查/回滚或触犯 CI 文档门禁按 ❌，少量可独立剔除 churn 按 ⚠️。
