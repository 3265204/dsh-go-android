# Contributing

[简体中文](CONTRIBUTING.md) · [Home](README.en.md)

## External pull requests

This repository does not accept external pull requests. Please report suggestions and issues through [Issues](https://github.com/3265204/dsh-go-android/issues/new/choose) with the usage scenario and expected behavior.

## Development environment

- Use the Flutter and Dart versions pinned by the repository.
- Android uses JDK 17 and the Android SDK.
- Runtime output lives in `runtime/`; the Dart client protocol lives in `src/packages/dsh_client/`.
- Kotlin sources live only in `src/kotlin/` under package root `dsh.app` and are wired in through Gradle `sourceSets`.

## Change rules

- Read [AGENTS.md](AGENTS.md) before editing. Follow the Flutter/Kotlin split, Material You visual rules, and the rule that removed features stay removed.
- Do not reintroduce `dsh_remote`, `dartssh2`, or remote protocol implementations; remote connections and execution hosts belong to plugins.
- After changing `src/flutter/lib/l10n/parts/*.arb`, run `python3 src/flutter/tool/l10n_merge.py`; do not edit `src/flutter/lib/l10n/gen/` by hand.
- When removing a feature, also remove its assets, dependencies, native channels, Manifest components, and documentation entry. Do not leave compatibility shells.
- Do not commit secrets, personal settings, real conversations, device serial numbers, or build caches.

## Checks

Run from the repository root with Flutter, JDK 17 and the Android SDK configured.

```bash
(cd src/flutter && flutter pub get && flutter analyze --no-pub)
(cd src/flutter/android && ./gradlew :app:compileX64DebugKotlin)
python3 src/flutter/tool/l10n_merge.py --check
make test
```

Do not run `git commit`, `git push`, or build an APK unless explicitly requested.
