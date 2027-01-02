# Settings

Tap the gear at the bottom of the chat list to open Settings; touch and hold it to search right away. The round button beside it opens All features, which ends with shortcuts to common settings. In Web mode, tap the app logo and choose **App settings**.

<!-- nav: commonSettings -->
`Settings`  [Open](dshgo://open/settings)

On Android, setup explains each supported permission and lets you allow or skip it separately. A system grant alone does not authorize AI file access or phone control. If you skipped or declined one, open [Settings › System permissions](dshgo://open/system-permissions) later. For command and file access in chats, see AI permissions below.

## Search

Tap **Search settings** at the top and type a name or everyday phrase in English or Chinese ("dark", "keep alive", "don't ask", "api key"). Renamed settings match their old names too. Tap a result to jump straight to that row; when nothing matches, you can send the question to the AI in a new chat.

## Account and engine

At the top of Settings, open [Account](dshgo://open/account) to manage your DeepSeek sign-in and API key or check your balance. Open [Local engine](dshgo://open/engine) to check status, start or stop the engine. See [Local engine](03-engine-hosts.md).

## AI and chats

- **Models** ([Open](dshgo://open/models)): manage providers and default models; see [Models and providers](02-models.md).
- **AI permissions** ([Open](dshgo://open/permission)): control how chats run commands and edit files; see AI permissions below.
- **Reply preferences and presets** ([Open](dshgo://open/personalization)):
  - **Personal preferences** (local engine only): standing instructions for new chats; clear and save to remove them.
  - **Visual replies** (local engine only): on by default, letting the AI reply with charts (line, bar, scatter, radar, gauge, heatmap, Gantt, funnel, waterfall, box plot, candlestick and more), function plots, comparison cards and tappable options, hand you a small calculator, quiz, timer (it alerts you even with the app in the background) or checklist you can drag and tap that works out results on the spot, or build a small web app you can use right in the chat. Cards fill in while they are written, charts and tables open full screen to zoom, and a long press on a card or chart saves or shares it as a picture or copies its data. Tap **Restart now** after changing it.
  - **Agent presets** ([Open](dshgo://open/agent-presets)): pick the default working preset for new chats, or create, copy and edit presets. Coding presets such as **Standard mode** and **PTC mode** include `bash`, `run_code` and other tools; pure persona presets may carry no tools at all.

## Tools and plugins

- **Phone control** ([Open](dshgo://open/phone)): see [Phone control](04-phone-control.md).
- **Web search** ([Open](dshgo://open/web-search)): set the current host's search API key or switch to **New search API**.
- **Images and video** ([Open](dshgo://open/media)): manage the current host's media providers, API keys and default models. Image and video services for the same provider and origin can share one key (consumers are listed in details). Enter the API root URL rather than a full generation endpoint; changing origin or reusing a key across origins asks for confirmation. **Check saved configuration** validates local settings only and does not check keys, balance or model permissions online. If the plugin is missing, tap **Install on this host**; see [Chat](01-chat.md) for usage.
- **Plugins** ([Open](dshgo://open/plugins)): see [Plugins](08-plugins.md); some plugins add rows below.

## System and privacy

- **System permissions** ([Open](dshgo://open/system-permissions)): review the system permissions each feature uses.
- Tap **Default digital assistant** and choose **DSH** in Android's assistant list. On supported phones, assign **Digital assistant** to a long press of the power or side button. Unlock the phone and hold the button to chat over your current app. The keyboard is the default. Opening the panel never sends a message. Tap outside to dismiss or expand to open DSH.
  - Follow-ups in the same panel stay in the current conversation. When text fades at the top, scroll back to read earlier messages. Reopening the assistant starts a new chat. To continue a previous chat, tap its notification or open it from the conversation list in DSH.
  - The panel shows Markdown headings, lists, quotes, tables and regular code blocks. Tap a DSH settings link in a reply to open that page, or hold text to copy it. You can also tap prompts to finish local setup, choose a model or check the engine.
  - You can close the panel as soon as you tap **Send**. The local engine keeps working. Check your notifications for approvals, questions and requests to take over. Tap a result notification to open its conversation. Tap **Stop** to interrupt a running turn. The panel closes automatically for main-screen actions.
  - Allow DSH notifications in Android. Choose conversation alerts under **Settings → Notifications** in DSH. For phone controls, also allow confirmation notifications in Android.
  - On Android 12 or later, if DSH was already your default assistant before the update, select DSH again in Android settings. When Android allows it, the panel shows a thumbnail of the screen as it appeared when you opened the assistant. Tap **Attach current screen** to include the screenshot. Tap again to remove it. Sending a screenshot requires a model that accepts images.
  - Tap the thumbnail to enlarge the screenshot. Tap a target or drag to circle an area. **Undo** removes the last circle. **Cancel** keeps the annotations you had before editing. Tap **Done** to select the marked screenshot. It goes with your first question when you tap send. The AI decides whether to use phone controls based on your request. Your existing permissions and confirmation settings still apply.
  - **Automatically attach current screen** is off by default. Turn it on to preselect screenshots when available. When you tap send, the selected screenshot goes to your chosen model with your question and is saved in the chat. If Android or the current app blocks screenshots, you can still ask a question without attaching the screen. Check your system assistant settings to see whether Android allows screenshots.
- **Assistant voice input** is an optional SenseVoiceSmall download in **AI personalization** during setup. Download, resume or delete it later under **Settings → Reply preferences and presets → AI personalization**. With voice mode enabled, allow the microphone on first use. The assistant starts listening when invoked. Turn off voice mode to use the keyboard and tap the microphone only when needed. Pause or tap stop to transcribe up to 30 seconds of speech on this phone. Edit the draft before tapping send. The chat model never receives the recording.
- **Notifications** ([Open](dshgo://open/notifications)): select the alerts you want and allow notifications in Android settings. Android controls sounds, banners and lock-screen visibility.
- **Privacy and sharing** ([Open](dshgo://open/privacy)):
  - **My shared links** ([Open](dshgo://open/shared-links)): see [Sharing and replay](07-sharing.md).
  - **Share configuration**: choose settings, plugins, skills and preferences to share. Check for private information before sharing.

## Appearance and language

- **Theme** ([Open](dshgo://open/appearance)) and **Collapse steps after each reply**: see [Appearance](09-appearance.md).
- **Home and controls** ([Open](dshgo://open/interface)):

  - **Default home screen**: choose **Native** or **Web**. See [Web mode](05-web.md).
  - Chat and shortcuts: toggle new-chat **Chat suggestions**, **Send with hardware Enter**, **Table tint**, and configure **Swipe-left shortcuts** (see [Chat](01-chat.md)).
  - **Sounds & haptics**: Adjust haptics, interface sounds, and the launch sound separately. Interface sounds and the built-in launch sound default to off. The first-run appearance step only enables interface sounds.
- **Language**: **System**, **简体中文** or **English**.

## Engine and performance

- **Background running** ([Open](dshgo://open/background)): see [Troubleshooting](11-faq.md).
- **Performance** ([Open](dshgo://open/performance)): choose a performance mode, animations and refresh rate.
- **Engine parameters** ([Open](dshgo://open/engine-settings)): **Runtime** (**Subagent**, **Agent loop**, **Command execution**) and **Plugins** (**Plugin inventory** and plugin-specific settings).

## Help and about

- **Help**: drafts a question about the app in a new chat. Nothing is sent until you choose to send it. This shortcut is hidden in Web mode.

- **Diagnostics** ([Open](dshgo://open/diagnostics)): save or share a ZIP of recent logs; runtime details are included in the ZIP. It is created on the device and not sent automatically. See [Troubleshooting](11-faq.md).
- **About Minnow** ([Open](dshgo://open/about)):

  - **Version**: check your version name and build number. Minnow Dev does not prompt you to install updates for the stable app.
  - **Check for updates**:
    - Review the changes, tap **Update now**, then **Install** after verification, or **Skip this version**. An APK signed with a different key cannot update this installation. Check the source and signing identity before proceeding. Uninstalling would erase local chats, runtime and settings.
    - Android may require separate permission to install apps. Grant it only if you trust the source.

  - **Check automatically**: on by default, checking on launch or resume at most once per 24 hours after a successful check; skipped versions aren't offered again and nothing installs automatically.
  - **Open-source licenses**: view notices for the app and its third-party components.

## AI permissions

<!-- nav: commonSettings,hubSettingsAiPermissions -->
`Settings › AI permissions`  [Open](dshgo://open/permission)

- **Current chat**: shown when a chat is open; changes that chat only.
- **Default for new chats**: **Read only**, **Workspace write** or **Full access**. Selecting **Full access** asks **Turn on Full access?** first; on the local engine, native new chats and automations run commands and edit files without asking (Web mode, Safe mode and existing chats aren't affected). Switching back leaves already-created chats unchanged.
- **Access phone files** lets the local engine use shared storage via `/sdcard` with Android storage permission. Changing it restarts the engine and interrupts the current reply. Revoke the Android permission in system settings to remove system access.

Manage phone control confirmations and app rules in [Settings › Phone control](dshgo://open/phone).
