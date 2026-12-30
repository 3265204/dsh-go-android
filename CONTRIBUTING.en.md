# Contributing

[简体中文](CONTRIBUTING.md) · [Setup and checks](docs/development.md) · [Architecture](docs/architecture.md)

We welcome fixes, features, translations, tests and documentation. Small changes can go straight to a pull request. For protocol changes, permissions, data migrations or large refactors, consider discussing the use case and approach in [Issues](https://github.com/DSH-Android-Community/dsh-go-android/issues) first. [Report security issues privately](SECURITY.en.md).

## From a branch to a pull request

1. Create a topic branch from this repository’s current `main`. If you do not have write access, fork the repository first. Target `DSH-Android-Community/dsh-go-android:main`, not the original upstream project.
2. Keep each PR focused on one problem. For fixes, try to add a regression test that fails before the change and passes afterward. Leave unrelated formatting, renames and dependency updates out.
3. Run the relevant checks below. Stage only the intended paths, inspect `git status --short` and `git diff --cached`, and keep keys, SDK settings, runtime archives, build caches and real user data out of the diff.
4. Use an English type and a Chinese summary for commit titles: `type: 中文摘要`, for example `fix: 修复横屏下弹窗按钮被键盘遮挡的问题`. Push your topic branch to your remote, then open a PR on GitHub. Use a draft for work still under discussion.
5. Explain tradeoffs in review, update the same branch and rerun affected checks. If you disagree with feedback, share the use case, test or implementation detail behind your decision.

## Checks

Start at the repository root after [setting up dependencies](README.en.md#develop-from-source).

| Change | What to check |
| --- | --- |
| Docs or project skills | `git diff --check`; verify relative links, examples, skill metadata and commands. |
| Flutter UI, state or client protocol | `make analyze-flutter` and `make test-flutter`. Include redacted before/after views for UI changes, covering rotation, light/dark mode and large text. |
| Android or platform channels | `make test-android` and Flutter tests for both ends of a channel. State which permissions, installation and virtual display paths you checked on a device. |
| Translation or resources | Run `make i18n` after editing Flutter ARB parts, then `make test-i18n`. Commit the source parts, not build output. See [localization](docs/i18n.md). |
| Cross-cutting changes | `make test` covers localization, Flutter and Android JVM tests. For installation or upgrades, also check the [release checklist](docs/development.md#发布前检查). |

## What to include in the PR

- **Problem and expected behavior:** describe how to reproduce it, what happens now and what should happen instead. Link related issues if available.
- **Changes and scope:** explain what changed, what stayed the same and any effect on existing data or permissions.
- **Verification and limits:** list commands, results and devices actually used. Explain skipped checks and distinguish simulated results from device tests.
