# DSH Go

DSH Go is the Android client for [DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness), built from a Flutter UI, a Kotlin Android host, the Dart client protocol, and an embedded DSH runtime. Model requests go to the provider you configure; the core owns local engine state, while remote connections and execution hosts belong to the plugin layer.

This repository, `dsh-go-android`, is a community-maintained Android-only fork and is not an official project.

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
flutter/            Flutter UI, Android glue, and assets
kotlin/             Kotlin native sources under dsh.app
packages/dsh_client Dart client protocol
runtime/            Embedded runtime output
```

- Kotlin sources live only in `kotlin/` and are wired into Gradle through `sourceSets`; `flutter/android` contains no Kotlin sources.
- The application id remains `io.github.ccch1mneyyy.dsh_app`.
- UI strings are maintained in `flutter/lib/l10n/parts/` and regenerated with `python3 flutter/tool/l10n_merge.py`.

## Validation

```bash
export PATH=/home/admin/AI/cache/flutter-psync/bin:$PATH
export PUB_CACHE=/home/admin/AI/cache/pub-cache
cd flutter && flutter analyze --no-pub

export JAVA_HOME=/home/admin/AI/cache/toolchain/jdk17
export ANDROID_HOME=/home/admin/AI/cache/toolchain/android-sdk
export GRADLE_USER_HOME=/home/admin/AI/cache/toolchain/gradle-home
cd flutter/android && ./gradlew :app:compileX64DebugKotlin
```

See [AGENTS.md](AGENTS.md) and [CONTRIBUTING.md](CONTRIBUTING.md) for development rules, and [ASSETS.md](ASSETS.md) plus [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for assets and licenses.

## Origin and license

This repository is a modified version of [ccch1mneyyy/dsh-Go](https://github.com/ccch1mneyyy/dsh-Go). Copyright in the original project remains with its author and contributors. This repository has simplified, restructured and modified it since December 2026; see the commit history and source for details.

The main source code is licensed under [AGPL-3.0](LICENSE). Sources and licenses of third-party code and assets are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and [ASSETS.md](ASSETS.md). The DSH Go name and brand artwork belong to the original author and are outside the AGPL grant; modified releases must use their own name and artwork.
