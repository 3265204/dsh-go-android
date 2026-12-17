# AGENTS.md

dsh-go：Flutter UI + Kotlin Android 宿主 + Dart 客户端 + 内置 DSH runtime。

## 目录

```text
src/flutter/              Flutter 工程：lib、android、assets、shaders、tool
src/kotlin/dsh/app/       Android 原生源码（Kotlin）
src/packages/dsh_client/  Dart 客户端协议
test/flutter/             Flutter 测试，按功能分组
test/android/java/        Android 本地 JVM 测试
runtime/                  本地提供的运行时构建输入（不入库）
.agents/skills/           可复用检查技能
```

- **FL / KT 分离**：Kotlin 源码只放 `src/kotlin/`，通过 `src/flutter/android/app/build.gradle.kts` 的 `sourceSets` 接入；`src/flutter/android` 不再放 Kotlin 源码。
- Kotlin 包统一 `dsh.app`，路径 `src/kotlin/dsh/app/...`；`applicationId` 保持 `dsh.go.android`，保证升级安装。
- 远程连接、执行主机、远程状态归插件层；核心只保留本地引擎 seam。不要重新引入 `dsh_remote`、`dartssh2` 或远程协议实现。

## 产品与视觉偏好

- 保留原版 DSH Go 的页面结构和信息密度，不重做“AI 风”美术。
- 默认 Material You，跟随壁纸取色；不要玻璃拟态、超椭圆圆角、夸张动效。
- 设置页参考三星 One UI：全宽扁平列表，不用卡片容器；层级靠点线面：
  - 分组标题使用主色文字，不再加圆点。
  - 组内使用细分隔线，左右 24dp 缩进。
  - 行高 56/68dp，左右内边距 24dp。
  - 行内不显示右侧灰色状态小字（`value` 文案不绘制）。
  - 圆角保持克制：卡片 8、抽屉 12、弹层 24。
- 文案避免 `A · B` 中间点，中文用逗号/顿号，英文用逗号。
- 已删除的功能保持删除：伙伴小屋、桌宠、鲸屿、社区、工坊、酒馆、语音伴侣与旧远程界面。
- 手机操控单独模块，后续对齐 MaaMeow；定时保活后续在 Kotlin 原生层按 MaaMeow 的 AlarmManager + JobScheduler 方案实现。

## 代码品味

- 少写代码；短函数、短文件；按职责拆分，不为拆分制造空壳。
- 删除功能时同步删除目录、Manifest 组件、Gradle/Kotlin 引用、资源与文档入口，不留兼容占位和死代码。
- 不手改生成物：`src/flutter/lib/l10n/gen/` 由 l10n 工具生成；改 `src/flutter/lib/l10n/parts/*` 后运行 `src/flutter/tool/l10n_merge.py`。
- 只在真实边界做防御；内部路径信任类型与上层保证。
- 注释写 Why / 不变量 / 坑点，不复述代码。

## 验证

在仓库根目录执行，先配置 Flutter、JDK 17 和 Android SDK。

```bash
(cd src/flutter && flutter pub get && flutter analyze --no-pub)
(cd src/flutter/android && ./gradlew :app:compileX64DebugKotlin)
python3 src/flutter/tool/l10n_merge.py --check
make test
```

除非用户明确要求，不 build APK、不 commit、不 push。
