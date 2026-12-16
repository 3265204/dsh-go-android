# Troubleshooting

## Messages won't send, or no reply comes

Check the host status at the bottom of the chat list:

- **This phone**: open the engine page to check status and **Logs**; on startup failure, the failure card links straight to logs and diagnostics.

- If no model is configured, **Choose model** prompts you to enter an API key or add a provider.

Reset and uninstall both erase on-device data; you rarely need them for troubleshooting.

<!-- nav: commonSettings,phoneEngineDiagnostics -->
`Settings › Diagnostics`  [Open](dshgo://open/diagnostics)

Export a diagnostics bundle when reporting bugs (version, device, bounded engine logs and captured errors; not full system logs or complete crash stacks. The app strips keys and tokens, but inspect the file before sharing). Or tap **Let the AI read diagnostics** so the bundled `dsh-go-support` skill inspects a bounded snapshot and drafts an issue.

### Crashes and automatic failure analysis

- Local records: keeps only bounded error categories, limited app source locations (plus process-exit reasons on Android 11+), never exception bodies, recordings or chat text.
- Ask the AI: in any local chat, ask it to check the recent crash; supported versions expose a diagnostics tool to read sections on demand without manual exports or Phone control. Safe mode or older runtimes fall back to the published snapshot.
- **Automatic failure analysis** (off by default): when enabled, and only while foregrounded and connected to the local engine, sends allowlisted version, device/OS, error category, source location, and exit reason to your local model provider (model charges may apply; chat bodies, recordings, credentials, raw logs and input-method evidence are excluded).
- Boundaries: runs in a separate tool-free chat without changing your current chat, applying fixes or posting publicly; matching failures are grouped and failed attempts aren't retried automatically. Disabling it or backgrounding the app stops new requests (sent data cannot be retracted). If local records can't be read or saved, analysis pauses and offers local-only recovery that skips old failures without resending.

### Input-method or keyboard problems

- After reproducing the issue, tap **Capture recent events** under **System input-method diagnostics** and confirm the native prompt. It only reuses an already connected Shizuku, Sui, wireless-debugging or Root channel (configure one via **Phone-control permissions (optional)** if needed) and never requests permissions automatically or touches text inputs.
- Runs a one-time bounded read of the last 2 minutes (up to 64 show/hide or input-connection-closed events from this app), excluding typed text, candidates and raw logs (some systems return 0 matches; 0 doesn't prove the keyboard is healthy). Backgrounding, leaving Diagnostics or clearing cancels it.
- Results stay in memory and are included only when you tap **Let the AI read diagnostics** or export manually (never in automatic snapshots); clear anytime or restart to drop them (exported files cannot be retracted).

## The engine stops in the background, or notifications don't arrive

<!-- nav: commonSettings,phoneEngineKeepAlive -->
`Settings › Background running`  [Open](dshgo://open/background)

- Android (local): disable battery optimization, keep the "engine running" notification, and lock the app in Recents. After full process reclamation, a local engine with saved launch options requests restart (except manual stops or temporary env launches), without replaying interrupted commands or phone actions.
- Android enhanced keep-alive: supported versions offer separate **Silent audio protection** and **Background location protection** switches (both off by default, active only while a local task runs in the background; higher battery use, still not guaranteed against system kills). Location uses approximate access ("Allow all the time" on Android 10+; adjust via **Current status**), never stores or sends coordinates, and turning the switch off doesn't revoke the system permission.

- **Notifications**: turn on your preferred alerts under [Notifications](dshgo://open/notifications) and allow them in Android settings.

## The engine keeps failing to start

- **Safe mode**: **Automatic Safe mode** is on by default (skips plugins after two consecutive failed starts), or tap **Start in Safe mode** manually; fix the issue and tap **Return to normal mode** (Web settings changed in Safe mode aren't saved).
- **tawcroot fast launch** (on by default) and **Direct local engine launch** (off by default): under **Developer options** in **Diagnostics** (mutually exclusive). If either fails, the app falls back to compatible launch automatically without counting as a failed start or entering Safe mode, and reports the cause (**tawcroot failed to start** / **Direct launch failed** / **Fallback reason**). To retry, stop the engine first, then re-enable the switch.
- **Tidying plugin files**: switching launch modes or upgrading may show **Tidying plugin files** once while converting hard links or old layouts into ordinary files; if storage is short it reports the deficit or uses compatible launch without losing files.

## The app can chat, but headless reports MISSING_CREDENTIAL

`dsh --profile headless` runs a standalone one-shot task without the interactive credential store or DeepSeek account service, so it does not reuse the app's sign-in or saved keys.

- The default DeepSeek API route requires `DEEPSEEK_API_KEY` (checked in order: process env → launch dir `.env` → `$DSH_HOME/.env`; an exported empty variable shadows `.env` and must be unset).
- A DeepSeek account token cannot be used as `DEEPSEEK_API_KEY`; configure an API key separately for headless, and keep real keys out of chats, issue reports and repos.
- Custom profiles use their own configuration.

## Phone control doesn't work

The top of the Phone control page states what is missing:

- The switch is off, or the local engine isn't running;
- The local runtime is missing or in Safe mode;
- Android Accessibility is off (tap **Turn on**; sideloaded APKs must allow restricted settings first).

## The floating bar is in the way

Drag the bar to the left, center or right at any height, drag it off a side edge to shrink it to a ball, or tap the icon at its left end (or **Shrink to a ball** in the expanded card). To let it fold away automatically, turn on **Collapse when idle** (off by default) under the floating bar settings so an idle capsule shrinks to a ball on its own; idle balls fade and tuck half off-edge, and you can lower **Idle opacity** further.

## A plugin is installed but doesn't show up

Check that the plugin is enabled, restart the local engine if prompted, and check the display options in its details. Only plugins that support native UI show native panels.

## What the app sends

<!-- nav: commonSettings,hubPrivacy,usageStatsTitle -->
`Settings › Privacy and sharing › Send anonymous usage stats`  [Open](dshgo://open/usage-stats)

Usage statistics are off by default. If enabled, the app reports daily feature counts, model usage, crashes, device information and a rotating installation ID, not conversations, files or accounts. Turning this off stops collection and reporting, including daily activity, and clears unsent records. This setting does not control the separate Google ML Kit statistics below.

## Local text recognition and Google ML Kit

<!-- nav: commonSettings,hubSettingsPhoneControl -->
`Settings › Phone control`

- Android Phone control uses bundled Google ML Kit Chinese text recognition (`com.google.mlkit:text-recognition-chinese:16.0.1`) by default; turn it off under **More settings** -> **Text recognition**. Recognition runs on device and never sends screenshots or text to Google (they may be sent to your configured model), while Google's SDK collects device model, app version and timing telemetry independently of the anonymous stats switch above.
- Turning it off prevents new recognition or SDK initialization (in-flight work may finish), without uninstalling the SDK or clearing prior SDK stats.
- See [Google ML Kit terms](https://developers.google.com/ml-kit/terms) and [Android SDK data disclosure](https://developers.google.com/ml-kit/android-data-disclosure).

## The guide doesn't match what I see

This [guide](../README.md) covers the Android fork. Check your version under [About DSH Go](dshgo://open/about). If navigation differs, follow your installed app.
