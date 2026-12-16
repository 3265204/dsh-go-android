# Settings

Tap the gear at the bottom of the chat list to open Settings; touch and hold it to search right away. The round button beside it opens All features, which ends with shortcuts to common settings. In Web mode, tap the app logo and choose **App settings**.

<!-- nav: commonSettings -->
`Settings`  [Open](dshgo://open/settings)

During setup, grant system permissions for the features you need. If you skipped or declined one, open [Settings › System permissions](dshgo://open/system-permissions) later. For command and file access in chats, see Permissions below.

## Search

Tap **Search settings** at the top and type a name or everyday phrase in English or Chinese ("dark", "keep alive", "don't ask", "api key"). Renamed settings match their old names too. Tap a result to jump straight to that row; when nothing matches, you can send the question to the AI in a new chat.

## Account and engine

Open [Account](dshgo://open/account) to check your DeepSeek sign-in and balance, or [Local engine](dshgo://open/engine) to check engine status.

## AI

- **Models** ([Open](dshgo://open/models)): manage providers and default models; see [Models and providers](02-models.md).
- **Permissions** ([Open](dshgo://open/permission)): control how chats run commands and edit files; see Permissions below.
- **Personalization** ([Open](dshgo://open/personalization)):
  - **Personal preferences** (local engine only): standing instructions for new chats; clear and save to remove them.
  - **Visual replies** (local engine only): on by default, letting the AI reply with charts (line, bar, scatter, radar, gauge, heatmap, Gantt, funnel, waterfall, box plot, candlestick and more), function plots, comparison cards and tappable options, hand you a small calculator, quiz, timer (it alerts you even with the app in the background) or checklist you can drag and tap that works out results on the spot, or build a small web app you can use right in the chat. Cards fill in while they are written, charts and tables open full screen to zoom, and a long press on a card or chart saves or shares it as a picture or copies its data. Tap **Restart now** after changing it.
  - **Agent presets** ([Open](dshgo://open/agent-presets)): pick the default working preset for new chats, or create, copy and edit presets. Coding presets such as **Standard mode** and **PTC mode** include `bash`, `run_code` and other tools; pure persona presets may carry no tools at all.

## Capabilities

- **Phone control** ([Open](dshgo://open/phone)): see [Phone control](04-phone-control.md).
- **Web search** ([Open](dshgo://open/web-search)): set the current host's search API key or switch to **New search API**.
- **Plugins** ([Open](dshgo://open/plugins)): see [Plugins](08-plugins.md); some plugins add rows below.
- **Images and video** ([Open](dshgo://open/media)): manage the current host's media providers, API keys and default models. Image and video services for the same provider and origin can share one key (consumers are listed in details). Enter the API root URL rather than a full generation endpoint; changing origin or reusing a key across origins asks for confirmation. **Check saved configuration** validates local settings only and does not check keys, balance or model permissions online. If the plugin is missing, tap **Install on this host**; see [Chat](01-chat.md) for usage.

## Appearance

- **Theme** ([Open](dshgo://open/appearance)), **Chat text size** and **Collapse steps when done**: see [Appearance](09-appearance.md).

## General

- **Interface** ([Open](dshgo://open/interface)):

  - **Home**: choose **Native** or **Web**. See [Web mode](05-web.md).
  - Chat and shortcuts: toggle new-chat **Chat suggestions**, **Send with hardware Enter**, **Table tint**, and configure **Swipe-left shortcuts** (see [Chat](01-chat.md)).
  - **Sounds & haptics**: adjust touch feedback, haptics while replying, interface sounds and launch sound.
- **Language**: **System**, **简体中文** or **English**.
- **Notifications** ([Open](dshgo://open/notifications)): select the alerts you want and allow notifications in Android settings. Android controls sounds, banners and lock-screen visibility.
- **Performance** ([Open](dshgo://open/performance)): adjust animation, blur and refresh rate.
- **Background running** ([Open](dshgo://open/background)): see [Troubleshooting](11-faq.md).
- **System permissions** ([Open](dshgo://open/system-permissions)): review the system permissions each feature uses.
- **Privacy and sharing** ([Open](dshgo://open/privacy)):
  - **My shared links** ([Open](dshgo://open/shared-links)): see [Sharing and replay](07-sharing.md).
  - **Share configuration**: choose settings, plugins, skills and preferences to share. Check for private information before sharing.
  - **Send anonymous usage stats** ([Open](dshgo://open/usage-stats)): off by default. See [Troubleshooting](11-faq.md) for details.
  - **Upload chat logs to DeepSeek**: shown when the current host provides it.

## Hosts

- **Local engine** ([Open](dshgo://open/engine)): see [Local engine](03-engine-hosts.md) for start, stop and reset.
- **Engine parameters** ([Open](dshgo://open/engine-settings)): **Runtime** (**Subagent**, **Agent loop**, **Command execution**) and **Plugins** (**Plugin inventory** and plugin-specific settings).

## Help and about

- **Help**: starts a new chat asking what the app can do so the AI answers from this guide (hidden in Web mode).

- **Diagnostics** ([Open](dshgo://open/diagnostics)): inspect the environment, export a diagnostics bundle, **Let the AI read diagnostics**, or turn on **Automatic failure analysis** (off by default); see [Troubleshooting](11-faq.md).
- **About DSH Go** ([Open](dshgo://open/about)):

  - **Version**: check your version name and build number.
  - **Check for updates**:
    - Review the changes, tap **Update now**, then **Install** after verification, or **Skip this version**. An APK signed with a different key cannot update this installation. Check the source and signing identity before proceeding. Uninstalling would erase local chats, runtime and settings.
    - Android may require separate permission to install apps. Grant it only if you trust the source.

  - **Check automatically**: on by default, checking on launch or resume at most once per 24 hours after a successful check; skipped versions aren't offered again and nothing installs automatically.
  - **Star DSH Go on GitHub** and **Open-source licenses**.

## Permissions

<!-- nav: commonSettings,featuresPermissions -->
`Settings › Permissions`  [Open](dshgo://open/permission)

- **Current chat**: shown when a chat is open; changes that chat only.
- **Default for new chats**: **Read only**, **Workspace write** or **Full access**. Selecting **Full access** asks **Turn on Full access?** first; on the local engine, native new chats and automations run commands and edit files without asking (Web mode, Safe mode and existing chats aren't affected). Switching back leaves already-created chats unchanged.
- **Access phone files** (local engine only): grants storage access so phone files appear under `/sdcard` in Linux for the AI to read and write. Toggling restarts a running engine and interrupts active replies.
- **Phone control confirmation**: opens **Confirmation** on the Phone control page; see [Phone control](04-phone-control.md).
