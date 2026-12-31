# Android 原生托管 DSH

这是独立安装的开发版本，应用 ID 为 `dsh.go.android.node`。它与正式版各自保存工作区、会话和登录状态，不自动迁移。未设置 `DSH_NATIVE_ENGINE=1` 时，Gradle 继续构建原有 Linux 版本。两种构建的输入分别在 `runtime/out-native/` 和 `runtime/out/`。

## 首次构建

在 Linux x86_64 上按[开发环境](../../docs/development.md)准备 Flutter、Android SDK 和 JDK。另需 Python 3.11 以上、Git、curl、Node.js 24、npm 和 Android NDK。以下命令在仓库根目录执行，示例使用 NDK r28c。

```sh
export ANDROID_NDK_HOME="$ANDROID_HOME/ndk/28.2.13676358"
make setup-flutter
python3 runtime/native/build.py x86_64
(
  cd src/flutter/android
  DSH_NATIVE_ENGINE=1 ./gradlew :app:verifyX64DebugRuntime :app:assembleX64Profile -Ptarget-platform=android-x64
)
```

x64 构建输出为 `src/flutter/build/app/outputs/apk/x64/profile/app-x64-profile.apk`。ARM64 对应 `arm64-v8a`、`:app:verifyArm64DebugRuntime`、`:app:assembleArm64Profile` 和 `android-arm64`。原生开关与 `DSH_SIDE_BUILD`、`DSH_RUN_BUILD` 互斥。Profile 用于本地实测。

## 只改 DSH 代码

首次构建会校验并缓存 [nodejs-mobile 24.24.0-0](https://github.com/digidem/nodejs-mobile/releases/tag/v24.24.0-0)，用锁文件执行一次 `npm ci`。保持 `runtime/.cache/native/` 内的依赖只读。在单独的目录里按 npm 的相对路径放入编译后的文件，例如 `@deepseek-ai/dsh-agent/lib/index.js`，将其上级目录传给 `--overlay`。

```sh
python3 runtime/native/build.py x86_64 --offline --overlay /path/to/overrides
```

覆盖发生在应用 Android 补丁之前。只放改过的文件即可，TypeScript 源码需先编译。不要用覆盖目录变更依赖。更新依赖时同时维护本目录的 npm 清单和锁文件，DSH 版本与 [runtime/engine.json](../engine.json) 一致。去掉 `--overlay` 重跑会还原锁定版本。`--offline` 只约束运行时构建，Flutter 和 Gradle 的缓存各自独立。

只改业务代码时只重做 `dsh.tgz` 并更新清单。重复上面的 Gradle 命令，再用同一签名的 APK 覆盖安装。当前整包交付，尚无在线热更新。启动时逐层核对安装标记，仅解压有变化的层。测试可运行 `python3 -m unittest discover -s test/tool -p test_native_runtime.py` 和原生开关下的 `:app:testX64DebugUnitTest`。

## 模型列表回归

当前 Android Node 的 `Intl.Segmenter` 在 04 上执行 `.segment()` 时触发 SIGSEGV。构建时为 DSH 的字素分割调用引入 `unicode-segmenter`，保留模型标签的长度和可见字符校验。升级 Node 或 DSH 时，应在设备上重测带中英文、组合字符和表情的模型列表。上述 Python 测试会从生成的两层归档加载实际解析器，并使误用原生分割的代码在桌面测试中也报错。

## 运行边界

- `DshService` 从 Android 原生库目录直接启动 Node 子进程。Flutter 仍通过回环地址访问 DSH 的本地接口。原生文件辅助库提供文件锁和同一文件系统内的排他发布。
- `deps.tgz` 存放第三方依赖，`dsh.tgz` 存放 DSH 包和补丁。应用私有目录沿用 `rootfs` 名称以复用路径约定，运行时没有 Ubuntu、PRoot 或 glibc。引擎代码与工作区、会话目录分开。
- 当前覆盖本地聊天、会话持久化和文件工具。未随包提供 Bash、Git、Python、Office、pnpm或桌面操控。应用内网页使用 DSH 自带的前端，支持浏览和启停内置插件。需要 pnpm 的安装、更新和卸载操作不可用。旧版额外补丁和工具没有全部移植，包括跨会话自动记忆。手机控制、登录和安全模式仍需分设备验证。

## ARM64 设备测试

在隔离测试包 `dsh.go.android.test` 完成一次普通启动后，运行 `bash test/tool/run_native_device.sh -s <设备序列号>`。可用环境变量 `ADB` 指定 adb 路径。脚本校验安装 ABI 并使用 APK 自带的 ARM64 Node，测试模型列表、旧会话读写、内置网页、插件清单、文件、搜索、归档和重启。对话使用临时目录和回环地址上的模拟模型，不需要真实账号或密钥。
