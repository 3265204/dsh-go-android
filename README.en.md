# Minnow

[简体中文](README.md) · [Download APK](https://github.com/DSH-Android-Community/dsh-android/releases) · [Developer guides (Chinese)](docs/README.md) · [Contribute](CONTRIBUTING.en.md)

An unofficial Android client for [DeepSeek Harness (DSH)](https://github.com/deepseek-ai/deepseek-harness). Manage chats and workspaces, switch models, use DSH plugins, or grant the assistant permission to interact with other apps.

**DSH runs in a native Android Node.js process.** Cloud model requests go to your chosen provider. You can chat without enabling phone control. Remote hosts may offer additional tools.

Minnow now uses a new Android application ID. You can install the default builds from both branches side by side. Each has its own data and permissions.

| Branch | English name | Chinese name | Application ID |
| --- | --- | --- | --- |
| `main` | Minnow | 小鱼同学 | `app.littlefish.android` |
| `dev` | Minnow Dev | 小鱼同学 Dev | `app.littlefish.android.test` |

**Keep the old app installed when switching package IDs.** Android installs the new package as a separate app. Chats, workspaces, settings and permissions do not transfer automatically. Export important conversations and back up your [workspace files](src/flutter/assets/skills/dsh-go-guide/en-03-engine-hosts.md) from the old app. Verify the backups before removing it.

## Install and use

1. On the [releases page](https://github.com/DSH-Android-Community/dsh-android/releases), look for an APK that matches your device, usually `arm64` on phones. Android 8.0 (API 26) or later is required. Not every release includes every architecture.
2. Follow the first-run setup to initialize the engine and [configure a model provider](src/flutter/assets/skills/dsh-go-guide/en-02-models.md). See [phone control and permissions](src/flutter/assets/skills/dsh-go-guide/en-04-phone-control.md) if you want to use other apps.
3. You can update in place when the package ID and signing key match. If Android reports a signature conflict, check the source and signer before uninstalling or clearing data. See [troubleshooting](src/flutter/assets/skills/dsh-go-guide/en-11-faq.md).

## Develop from source

Use Flutter ≥ 3.47.0 with Dart ≥ 3.13.4 and < 4, Android SDK, JDK 17, Python 3 and Make. Put Flutter on `PATH`, set `ANDROID_HOME` and `JAVA_HOME`, and set `flutter.sdk` and `sdk.dir` to absolute paths in `src/flutter/android/local.properties`. From the repository root:

```sh
make analyze-flutter
make test
```

After cloning or running `flutter clean`, use `make setup-flutter` to generate localizations and initialize Flutter dependencies. `make i18n-check` only needs Python 3 and Make. Flutter and JVM tests run independently. Before [building an APK](docs/development.md#构建-apk), use the [native runtime build script](runtime/native/README.md) to prepare Node and the two JS layers for the target ABI.

[Architecture](docs/architecture.md) · [Localization](docs/i18n.md) · [Submit a PR](CONTRIBUTING.en.md) · [Report a security issue privately](SECURITY.en.md)

## Origin and license

This Android-only fork has simplified and restructured [ccch1mneyyy/dsh-Go](https://github.com/ccch1mneyyy/dsh-Go) since December 2026. The original author and contributors retain their copyrights.

The main code is licensed under [AGPL-3.0](LICENSE). [Third-party licenses](THIRD_PARTY_NOTICES.md) apply separately. The upstream DSH Go name and brand artwork are outside the AGPL grant. Use your own name and [artwork](ASSETS.md) when distributing a modified version.
