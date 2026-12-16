# Plugins

Add abilities to DSH from the plugin market, and turn installed plugins on or off, change their settings or uninstall them. Plugins with a native UI appear above the composer, in the message menu and in panels.

Plugins install in the local engine. In Safe mode or while disconnected, the page explains which actions are unavailable.

## Plugins page

<!-- nav: commonSettings,hubPlugins -->
`Settings › Plugins`  [Open](dshgo://open/plugins)

Two tabs: **Installed** and **Plugin market**. Installed shows your plugins and **DSH official** components; some official components need **Get** to install first. Pull down or tap refresh at the top right.

The first time you open the plugin market, **Plugin marketplace risks and disclaimer** comes up: third-party plugins are submitted and maintained by their developers, and being listed or passing automated checks is no official endorsement or guarantee of safety. **I’ve read this. Continue** goes in and is not asked again; **Not now** stays out, and it asks again next time.

## Install

<!-- nav: commonSettings,hubPlugins,pluginsMarketTitle -->
`Settings › Plugins › Plugin market`

1. Search in **DSH Go Market** or **Community**, **Sort** by **Default**, **Trending**, **Most installed**, **Most liked**, or **Newest**, or filter by category and **Tags**, then tap a plugin for its description, **DSH Go features**, source, and required DSH version.
2. Tap the install button at the bottom; it names the target host.
3. If needed, choose **Restart engine** or **Later**. Restarting interrupts replies in progress.

If build scripts block the install, **Allow scripts and retry** appears. The scripts run on the target host; review the package list, then tap **Allow and retry**.

Web-only plugins in **Community** are hidden by default; use the button in the market to show them (tap **Hide Web plugins** to hide them again), or tap **Reset filters** if no results match.

If you’re asking AI in a chat on the Android local engine to make a native plugin, say “Build it, check it, and install it on this phone.” AI can install it from the folder it creates, without packaging it or asking you to import a file.

### Import from a local file (Android only)

**Import from local file** appears at the top of the **Installed** tab when you’re connected to the local engine on Android and plugin installation is allowed.

1. Tap the button and choose a `.tgz` file made with `npm pack`. The package’s `package.json` must declare `dsh.bundle`. ZIP files and folders aren’t supported. The limit is 32 MB compressed and 128 MB unpacked.
2. Check the package name, version, and source. Tap **Install** only if you trust the package. The plugin code will run in the local engine on this phone. If a plugin with the same name is already installed, the import is rejected rather than overwriting it.

## Turn on or off, settings, update and uninstall

- **Enable**: use the switch in the Installed list, or in the plugin's details. Some plugins need an engine restart.
- **Settings**: if a plugin has settings, open them from its details once it's enabled; see Edit plugin settings in the app below. Some plugins also add rows under Plugins on the Settings page.
- **Update**: in the plugin's market details, tap the update button. Updating uninstalls the old version first; if the new one fails to install, the plugin is left uninstalled and you can retry. The running engine keeps the old version until it restarts: on the local engine, a finished update shows **Engine restart needed**, where you can tap **Restart engine** right away or **Later**.
- **Uninstall**: in the details, tap **Uninstall** and confirm; you can tap **Undo** on the notice within 4 seconds, and leaving the app uninstalls it at once. The plugin is removed from the host; its data and settings are kept. Sometimes an engine restart is needed to remove it fully.
- **DSH official** components can be turned on or off but not uninstalled, and the switch applies to every chat on that host.

Plugins can't be installed or uninstalled in Safe mode.

## Connectors & MCP

<!-- nav: commonSettings,hubPlugins -->
`Settings › Plugins`  [Open](dshgo://open/plugins)

Open **Connectors & MCP** from the **Installed** tab to view accounts signed in to official connectors (such as Feishu, DingTalk, or Notion) alongside MCP servers running on the current host (connected tool count, connecting, needs authorization, missing credentials, stopped, or failed). Use **More actions** to **Test connection** or **Restart** a server; turning official connectors themselves on or off stays under the **DSH official** plugin group.

## Edit plugin settings in the app

Enable the plugin, then open **Settings** in its details. When the plugin supplies supported settings, the app shows switches, choices, text or number inputs directly, without switching to the web. Some changes take effect at once. If the page shows **Unsaved**, tap **Save** at the bottom and wait for **Applied**. For fields that need typing, tap **Done** in the sheet, then check whether the page still shows **Unsaved**. These changes apply to the plugin on the current host.

Some items can only be edited on the web. Their rows say **Edit this item on the web**; tap one to open the plugin's web settings. Other supported items on the same page remain editable in the app. If the plugin has no usable native settings page, follow its entry to the web interface.

Locked settings can't be edited, nor can those of a read-only or disconnected engine. If a save fails, check the reason shown and try again.

## Native UI

Plugins with a native UI can appear in these places:

- **Composer buttons**: capsules above the composer. Tapping one fills in the composer or runs an action; it never sends on its own.
- **Status line**: a live line above the capsules; several plugins take turns. Tap it to open the plugin's panel or run its action.
- **Message menu**: touch and hold an AI reply; plugin actions are below, grouped by plugin.
- **Panels**: on the **Plugins** tab of chat details, and in the Plugins group of All features.
- **Plus panel tools**: a plugin's tools in the composer's plus panel.
- **Chat actions**: actions on this chat in the side panel's **Info**, with the plugin's name on the right.
- **Turn notes**: a few words at the end of a reply's footnote.

Turn off any of these places in the plugin's details. To turn off the whole plugin, use **Enable**. Tap **Native UI** to see how it's running and any problems.

The first time a plugin reads your draft, clipboard or a reply, it asks first. It reads only after you tap **Allow**, and only when you tap it. Once allowed, it can't be revoked separately; turn off that place or the plugin instead.

Native UI requires the dsh-go bridge, which is built into the local engine.

## DSH Go market

The plugin market has two independent views that load without blocking each other: **DSH Go Market** and **Community**. Both support search, **Sort** (**Default**, **Trending**, **Most installed**, **Most liked**, **Newest**), category filtering, and multi-select **Tags**:

- **DSH Go Market** (default): lists every plugin in the official index, with **All**, **Official**, and **Made for DSH Go** scope filters and **Submit a plugin** at the bottom. The official index is cached locally for 6 hours; pull down to revalidate immediately.
- **Community**: uses **DSH Market Pro** by default (an open-source MIT third-party catalog maintained by Bruce Van — not affiliated with DeepSeek or DSH Go, and listing does not imply a security review). It offers clear categories, CDN mirror fallbacks, local caching, and both npm and Git sources (Git-sourced installs require GitHub access). You can switch to **dshfind** with one tap (broader npm coverage, though direct access from mainland China may be blocked); if a community source fails to load, **DSH Go Market** stays usable and you can tap **Switch source**.

When a package appears in both views, the official index's checked, pinned version takes precedence. Cards show install and like counts once available. Details let you tap **Like** at the top, and display installs, **Tags**, **DSH Go features** (such as **Native slots**, **Native cards**, **Media generation**, and **Native settings**), risk flags, **Community impressions**, minimum app version, screenshots, and localized descriptions. Liking and picking up to 2 tags under **Community impressions** (**Reliable**, **Well adapted**, **Useful**, **Polished**, **Fun**, **Great look**) need no sign-in—they are signed with an anonymous key generated on this device. Risk flags describe capabilities rather than a guarantee of safety; medium- and high-risk installations ask for confirmation.

Before installation or an update, the app compares the declared digest with npm registry metadata. An unavailable or mismatching digest stops the operation before removing an old version. This does not verify the bytes eventually downloaded by the host; that requires host protocol support. A connection change invalidates pending consent. Withdrawn installed versions show a warning. When **Send anonymous usage stats** is on, a finished install reports one anonymous, deduplicated install count in the background without blocking the install.

You can share a plugin link from its details. Opening the link shows the plugin details and does not install it automatically.

Open the Images and video card in **DSH Go Market** to install it without entering an npm package name.

<!-- nav: commonSettings,mediaSettingsTitle -->
`Settings › Images and video`  [Open](dshgo://open/media)

If the plugin is missing, tap **Install on this host** here. Return to this page to configure the provider and key. Installation is unavailable in Safe mode.
