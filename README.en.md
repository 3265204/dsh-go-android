# DSH Go

DSH Go is the Android client for [DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness), built from a Flutter UI, a Kotlin Android host, the Dart client protocol, and an embedded DSH runtime. Model requests go to the provider you configure; the core owns local engine state, while remote connections and execution hosts belong to the plugin layer.

This repository, `dsh-go-android`, is a community-maintained Android-only fork and is not an official project.

See the [developer docs index](docs/README.md) for the [architecture](docs/architecture.md), [setup and testing](docs/development.md), and [localization](docs/i18n.md) guides (Chinese).

## Features

- **Local engine**: run the DSH runtime on the phone and manage local sessions, providers, and credentials.
- **Chat and interactive cards**: streaming replies, timeline controls, syntax highlighting, charts, forms, and HTML mini-apps.
- **Plugins and connectors**: plugin marketplace, native plugin pages, MCP servers, and connectors such as Feishu, WeCom, DingTalk, and Notion.
- **Phone control**: Android accessibility, Shizuku/ADB, and system actions with explicit permission checks and switches.
- **Appearance and sharing**: Material You themes, wallpaper colors, custom icons and wallpapers, share cards, and encrypted share links.
- **System integration**: notifications, floating controls, home-screen shortcuts, in-app updates, and diagnostics.

The companion room, desktop pets, Whale Island, community, workshop, tavern, voice companion, and legacy remote UI have been removed; their assets, dependencies, native channels, and documentation entries are gone as well.

## Repository layout

```text
src/flutter/              Flutter app: lib, android, assets, shaders, tool
src/kotlin/dsh/app/       Android host sources (Kotlin)
src/packages/dsh_client/  Dart client protocol
test/flutter/             Flutter tests, grouped by feature
test/android/java/        Local Android JVM tests
runtime/                  Local runtime build inputs (not checked in)
```

- Kotlin sources live only in `src/kotlin/` and are wired into Gradle through `sourceSets`; `src/flutter/android` contains no Kotlin sources.
- The application id remains `dsh.go.android`.
- UI strings are maintained in `src/flutter/lib/l10n/parts/` and regenerated with `python3 src/flutter/tool/l10n_merge.py`.

## Validation

Use Flutter, Android SDK and JDK 17. Start at the repository root, put Flutter on PATH, set ANDROID_HOME and JAVA_HOME, and set flutter.sdk and sdk.dir to the absolute SDK paths in `src/flutter/android/local.properties`. The wrapper downloads and verifies Gradle 9.3.1 on first use.

```bash
(cd src/flutter && flutter pub get && flutter analyze --no-pub)
(cd src/flutter/android && ./gradlew :app:compileArm64DebugKotlin :app:compileX64DebugKotlin)
make test
```

From the repository root, `make test` runs both suites. Use `make test-flutter` or `make test-android` to run just one. Flutter must be given `../../test/flutter` explicitly because tests live outside the app directory.

Source compilation does not require a runtime. Before packaging, obtain and verify a matching runtime bundle from a trusted builder. This fork does not distribute the archives or their generator. ARM64 is not interchangeable with x64.

```text
runtime/out/<abi>/assets/runtime/manifest.json
runtime/out/<abi>/assets/runtime/<rootfs or base + engine archives>
runtime/out/<abi>/jniLibs/<abi>/{libproot,libproot-loader,libtalloc,libandroid-shmem}.so
```

```bash
# arm64-v8a
(cd src/flutter/android && ./gradlew :app:verifyArm64DebugRuntime)
# x86_64
(cd src/flutter/android && ./gradlew :app:verifyX64DebugRuntime)
```

Before merging assets, the preflight checks the ABI, runtime version, launch config, layered manifest fields, and each archive's byte count and SHA-256. If the manifest lists `jniLibs`, the four required native libraries are checked too. This does not authenticate the source or replace on-device first-launch and upgrade tests.

## Before releasing

- Android and Dart use the Flutter version from `pubspec.yaml` or an explicit `--build-name`. Choose an increasing `--build-number` and keep the release tag and update manifest consistent. Example filename: `dsh-go-android-1.0.1-arm64.apk`.
- Debug builds use only the debug key. Release builds require a local `src/flutter/android/key.properties` containing `storeFile`, `storePassword`, `keyAlias`, and `keyPassword`. Use an absolute keystore path or one relative to `src/flutter/android/app/`. Keep the key and passwords out of Git. Run `(cd src/flutter/android && ./gradlew :app:verifyReleaseSigning)` to check for missing configuration; Android build tools validate signing itself.
- A previously debug-signed installation cannot be upgraded in place using a different key. Preserve the installation and its data until a migration plan is in place. Source checks do not refresh existing APKs under `dist/`.

See [AGENTS.md](AGENTS.md) and [CONTRIBUTING.md](CONTRIBUTING.md) for development rules, and [ASSETS.md](ASSETS.md) plus [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for assets and licenses.

## Origin and license

This repository is a modified version of [ccch1mneyyy/dsh-Go](https://github.com/ccch1mneyyy/dsh-Go). Copyright in the original project remains with its author and contributors. This repository has simplified, restructured and modified it since December 2026; see the commit history and source for details.

The main source code is licensed under [AGPL-3.0](LICENSE). Sources and licenses of third-party code and assets are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and [ASSETS.md](ASSETS.md). The DSH Go name and brand artwork belong to the original author and are outside the AGPL grant; modified releases must use their own name and artwork.
