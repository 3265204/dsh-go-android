# Android 原生托管 DSH

Android 只打包原生 Node.js 引擎，原生库和资源从 `runtime/out-native/<abi>/` 读取。`main` 默认构建正式包 `app.littlefish.android`，`dev` 默认构建隔离测试包 `app.littlefish.android.test`。两者可以共存，各自使用独立的应用数据目录。更换包名不会自动迁移旧应用的数据。

## 首次构建

在 Linux x86_64 上按[开发环境](../../docs/development.md)准备 Flutter、Android SDK 和 JDK。另需 Python 3.11 以上、Git、curl、Node.js 24、npm、GNU Make、GCC、patch 和 Android NDK。以下命令在仓库根目录执行，示例使用 NDK r28c。

```sh
export ANDROID_NDK_HOME="$ANDROID_HOME/ndk/28.2.13676358"
make setup-flutter
python3 runtime/native/build.py arm64-v8a
(
  cd src/flutter/android
  DSH_SIDE_BUILD=1 ./gradlew -Ptarget-platform=android-arm64 :app:verifyArm64DebugRuntime :app:assembleArm64Debug
)
```

用以下命令检查成品 APK 的 ABI、原生库和两层 JS 内容。这个检查也会拒绝旧的启动库和系统镜像。

```sh
python3 test/tool/verify_native_apk.py src/flutter/build/app/outputs/apk/arm64/debug/app-arm64-debug.apk
```

x64 目标使用 `x86_64`、`:app:verifyX64DebugRuntime`、`:app:assembleX64Debug` 和 `android-x64`，检查 APK 时加 `--abi x86_64`。需要验证正式包身份时，设置 `DSH_SIDE_BUILD=0` 并使用相应的 Profile 构建任务。

## 本机命令行

[构建脚本](android_tools.py)按 [SHA-256 清单](tools.lock.json)下载 GNU Bash 5.3 和 20 个修订、Git 2.98.0、curl 8.24.0 和 CPython 3.14.11 的 Android 发行包。NDK 交叉编译 Bash、Git、HTTP 助手、Python 启动器和 node-pty。首次构建后可以用 `--offline` 重用本地缓存。

- 可执行程序和 Python 扩展由 APK 在 `nativeLibraryDir` 安装。标准库和许可在 `deps.tgz`。正常启动会更新私有命令别名、扩展链接和 Node 信任的 CA 证书。命令别名直接指向 APK 的可执行程序，其中 `pip`、`pip3`、`pnpm` 和 `dsoffice` 通过 [libdshcmd.so](command.c) 为解释器传参。安全模式跳过工具初始化。
- 在会话终端中运行 `bash`、`git`、`python3`、`pip`、`node` 或 `pnpm`。Git 支持本地仓库与 HTTP(S)，没有内置 SSH 客户端。pip 默认放入用户目录，优先使用纯 Python 包，依赖桌面二进制扩展的包需要 Android 版本。Android 10 及以上系统限制直接执行应用数据目录中的文件，安装在用户目录的命令行脚本需交给对应解释器运行。
- 终端使用普通应用 UID，Android Shell 工具另行授权。模型发起的 Bash 调用保留 DSH 权限检查。系统不提供桌面沙箱时，越出当前策略的命令需要明确批准。

## Office 预览和转换

默认将 [LibreOffice Kit](https://github.com/deepseek-ai/dsh-libreoffice-kit) 的 JS 适配层和官方 WASM 引擎放进 `dsh.tgz`。本机 DSH 的 Office 技能、工作区预览和终端共用这份引擎。手机无需安装 Office 套件，文档在设备本地转换。

- 普通启动加载 Office 技能，使用 `/system/fonts`。服务端同时转换一份文档，单次超时 120 秒。未安装原始字体时，字形和换行可能不同。
- `dsoffice capabilities --json` 显示当前引擎支持的格式。可运行 `dsoffice convert --input demo.docx --output demo.pdf`、`dsoffice render --input slides.pptx --output-dir images --pages 1` 或 `dsoffice recalculate --input sheet.xlsx --output recalculated.xlsx`。重算请用新的输出文件。
- 需要小体积 APK 时，在构建运行时的命令加上 `--without-office`。ARM64 测试构建可减少约 46 MiB 压缩资源。此选项不改变 npm 锁文件和首次下载的依赖。安全模式及轻量版不启用本地 Office 转换，Flutter 自带的表格和 PDF 阅读功能仍然可用。
- 文档转换和预览不需要 Python。编写 Office 脚本要额外准备相应的库和 Android 兼容依赖。

## 只改 DSH 代码

首次构建会校验并缓存 [nodejs-mobile 24.24.0-0](https://github.com/digidem/nodejs-mobile/releases/tag/v24.24.0-0)，用锁文件执行一次 `npm ci`。保持 `runtime/.cache/native/` 内的依赖只读。在单独的目录里按 npm 的相对路径放入编译后的文件，例如 `@deepseek-ai/dsh-agent/lib/index.js`，将其上级目录传给 `--overlay`。

```sh
python3 runtime/native/build.py arm64-v8a --offline --overlay /path/to/overrides
```

覆盖发生在应用 Android 补丁之前。只放改过的文件即可，TypeScript 源码需先编译。不要用覆盖目录变更依赖。更新依赖时同时维护本目录的 npm 清单和锁文件，DSH 版本与 [runtime/engine.json](../engine.json) 一致。去掉 `--overlay` 重跑会还原锁定版本。`--offline` 只约束运行时构建，Flutter 和 Gradle 的缓存各自独立。

只改业务代码时只重做 `dsh.tgz` 并更新清单。重复上面的 Gradle 命令，再用同一签名的 APK 覆盖安装。当前整包交付，尚无在线热更新。启动时逐层核对安装标记，仅解压有变化的层。测试可运行 `python3 -m unittest discover -s test/tool -p test_native_runtime.py` 和 `make test-android`。

## 模型列表回归

当前 Android Node 的 `Intl.Segmenter` 在测试模拟器执行 `.segment()` 时触发 SIGSEGV。构建时为 DSH 的字素分割调用引入 `unicode-segmenter`，保留模型标签的长度和可见字符校验。手机技能排序使用 Unicode 单词和中日文相邻字符对，保留应用名加权和停用过滤。升级 Node 或 DSH 时，应在设备上重测带中英文、组合字符和表情的模型列表及多技能选择。上述 Python 测试会加载打包模块和手机技能资源，并使误用原生分割的代码在桌面测试中也报错。

## 运行边界

- `DshService` 从 Android 原生库目录直接启动 Node 子进程。Flutter 仍通过回环地址访问 DSH 的本地接口。原生文件辅助库提供文件锁和同一文件系统内的排他发布。
- `deps.tgz` 存放第三方依赖，`dsh.tgz` 存放 DSH 包和补丁。`rootfs` 是兼容旧数据的私有目录名。首次升级会保留主目录和救援对话，旧文件链接转为可读文件，其他系统文件隔离存放。确认升级正常后，在「设置 → 本机引擎」中单独清理旧系统备份。
- 本机提供聊天、会话持久化、文件、搜索、工作区恢复、跨会话记忆、内置网页和插件启停。本机支持 Bash 终端、Git 和 Python。完整版提供 Office 文档预览、转换和表格重算。桌面操控未随包提供。
- 插件市场、分享导入和本机 DSH 共用插件管理器与锁定的 pnpm 11。使用复制模式，保留版本检查、发布等待时间和构建脚本审批。对显式指定的仓库，按配置目录记录包的来源，以便重启后仍能更新或卸载。含用户名、密码、查询串或片段的地址不写入来源文件。卸载或更新提示重启时，请重启本机引擎。后端插件与 DSH 使用同一应用身份，只安装可信来源。依赖桌面原生模块、系统包或其他操作系统的插件需要适配 Android。
- 官方可选插件按 Android 实际打包内容列出。「自定义插件索引」默认关闭，需要时在插件页启用，再到 DSH 的「发现」添加可信索引。APK 不预设第三方目录。
- 启动时用私有目录的真实路径加载认证、隐私、搜索和手机控制配置。内置手机 MCP 和技能通过应用的本地套接字通信，沿用每次启动的握手和权限检查，避免创建第二个 Node 进程。第三方 MCP 服务保留自己的传输方式。安全模式跳过手机控制和用户插件。手机工具的 Android sh 有单独的系统授权和用户开关。

## 带网页的插件

从仓库根目录运行 `npm pack ./test/tool/fixtures/web-plugin --ignore-scripts`，将生成的 `dsh-android-web-example-1.1.0.tgz` 传到手机。进入「插件 → 添加插件」导入本地包，核对名称与版本后安装。打开示例插件、组件和 Counter 标签页，分别点击计数按钮验证交互。关闭或卸载示例后，重新加载的客户端不应再列出 Counter。

[示例包](../../test/tool/fixtures/web-plugin/) 用 `dsh.bundle.patch` 声明 Android 组件，通过 `dsh.client` 和 `./client` 导出网页入口。客户端从 DSH 的模块加载器取得 React，向 `plugins.bundle.config` 注册包名，向 `plugins.row.config` 注册 `包名#组件编号`，向 `plugins.tab` 注册独立标签页。三个入口按需提供。图标由包内的 `icon` 路径指定。

Android 适配器使用当前 DSH 插件管理器的注册信息和渲染器。升级 DSH 后要检查构建补丁是否仍匹配，再验证导航、标签页切换和组件启停。插件自带的页面运行在本机 DSH 中，外部网址不能作为嵌入入口。请只安装可信的包。

## ARM64 设备测试

在隔离测试包 `app.littlefish.android.test` 完成一次普通启动后，运行 `bash test/tool/run_native_device.sh -s <设备序列号>`。可用环境变量 `ADB` 指定 adb 路径。脚本校验安装 ABI 并使用 APK 自带的 ARM64 Node，测试模型列表、旧会话读写、WebSocket 订阅与重连、取消和分支、文件和图片上传、内置网页、插件启停、安装、自定义仓库更新、卸载和失败回滚、终端输入和调整大小、命令审批、Git 和 Python、Office 文档预览与损坏文件、工作区创建和重名、文件保留、会话置顶、搜索、归档、重启、损坏的工作区索引、手机桥握手、自动记忆和上下文压缩。对话使用临时目录和回环地址上的模拟模型，不需要真实账号或密钥。要覆盖安全模式，先在测试包中进入一次安全模式，再切回正常模式。脚本会在临时目录里加载生成的救援配置。如果测试包还未生成这份配置，脚本会明确报告跳过。
