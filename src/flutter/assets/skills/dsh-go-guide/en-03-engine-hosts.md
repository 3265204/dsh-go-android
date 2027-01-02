# Local engine

DSH runs on your phone and manages chats, workspaces and plugins. Model requests still go to the provider you configure.

## First launch

Confirm installation of the on-device runtime, choose the appearance, then grant permissions for the features you want. The app checks again when you return. You can skip this step and come back to [System permissions](dshgo://open/system-permissions) later. Follow the prompts to connect a model.

If the runtime is not installed, go to [Local engine](dshgo://open/engine) and tap **Install runtime**.

## Start and stop

<!-- nav: commonSettings,hubSettingsEngine -->
`Settings › Local engine`  [Open](dshgo://open/engine)

- **Start**, **Stop**, **Restart**: stopping asks first; both stopping and restarting interrupt active chats.
- If the engine fails to start, the page shows the cause and ways to fix it, such as retrying, **Start in Safe mode** or viewing logs.
- **Start when DSH opens**: on by default. Once the runtime is installed, the engine starts when you open the app. Turn this off if you prefer to start it yourself.
- **Automatic Safe mode**: on by default. After two failed starts in a row, starts without plugins.
- **Start in Safe mode**: enter Safe mode by hand. Once fixed, tap **Return to normal mode**. Entering and leaving both restart the engine.
- **Logs**: the engine's live output.
- **Background running** and **Diagnostics**: see [FAQ](11-faq.md).

## Resume after restart and account notices

If a host restarted while chats were running, an **After the restart** banner appears at the top once reconnected: tap **Resume all** or **Details** to pick which interrupted chats to continue (unselected ones are left stopped). Important DeepSeek account or host notices also appear in a notice card at the top of the shell.

## Updates and data from previous versions

Android installs a new package ID as a separate app. Chats, workspaces, settings and permissions do not transfer automatically. Keep the old app while you export important chats and back up workspace files. The upgrade steps below apply only when the package ID and signing key match.

DSH runs in a native Android Node.js process. Routine updates replace changed engine components and keep workspaces, chats, settings and skills. The on-device terminal includes Bash, Git, Node.js and Python 3. Other commands depend on the device.

The first upgrade keeps your home and Safe mode data, converts old linked files and parks the previous system directories in a backup. Tools installed in those directories no longer run. If the upgrade stops, check free space and retry. Leave recovery directories intact.

After checking your chats, workspaces and skills, use **Remove previous runtime backup** under Settings › Local engine to reclaim space. This permanently deletes files you added to the old system directories. Diagnostic archives and chat logs cannot restore them.

## Workspace index recovery

<!-- nav: commonSettings,hubSettingsEngine,workspaceRecoveryEnable -->
`Settings › Local engine › Use a recovery workspace index`

If the local workspace index becomes damaged, switch to an isolated recovery index to rescue chats: enabling it restarts the local engine and rebuilds the list from existing folders without deleting the original index, chats, plugins or credentials (old custom names, order and archive state are not carried over, and empty folders may not appear). Tap **Use the original index again** anytime to switch back.

## DSH file sharing (Android)

<!-- nav: commonSettings,hubSettingsEngine,fileSharingWorkspaceTitle -->
`Settings › Local engine › Share workspace directory`

<!-- nav: commonSettings,hubSettingsEngine,fileSharingRootMaintenanceTitle -->
`Settings › Local engine › DSH data directory (maintenance mode)`

<!-- nav: commonSettings,hubSettingsEngine,fileSharingOpenFilesTitle -->
`Settings › Local engine › Open in file manager`

Shown on Android once the local runtime is unpacked. Exposes directories to external SAF file managers (such as MT Manager or Material Files); these folders do not appear over USB (MTP).

- **Share workspace directory** lets a file manager with SAF support read and write your workspace while DSH is running. Turning it off revokes bookmark access.
- **DSH data directory (maintenance mode)** stops the engine and blocks startup while sharing the full DSH data directory. This can expose private files. Enable it only for repairs and turn it off when done.
- **Open in file manager**: launches the system file browser, or shows manual mount instructions on ROMs without a native entry.

## Reset the runtime

<!-- nav: commonSettings,hubSettingsEngine,phoneEngineReset -->
`Settings › Local engine › Reset runtime`

Deletes data on this phone and reinstalls the runtime, to fix a runtime that won't start. In the dialog:

- **Keep interface settings and skills**: on by default.
- **Keep installed plugins and settings**: off by default.

With the defaults, chats, workspaces, plugins and settings are deleted, including custom model providers; the DeepSeek key saved in the app is filled back in. Anything else in the home folder (`/root`) goes too, including files in your workspaces, `AGENTS.md` and data that plugins store themselves, such as memories. The dialog spells out what will go; tap **Delete and reset** and the app reinstalls the runtime. A reset can't be undone, so export chats you need first with `/export` or **Export chat log** in All features.

## Uninstall the runtime

<!-- nav: commonSettings,hubSettingsEngine,localEnvUninstall -->
`Settings › Local engine › Uninstall runtime`

Frees up storage. Chats, workspaces, plugins, settings, interface settings and skills on this phone are all deleted, and nothing is reinstalled. To use this phone's engine again, tap **Install runtime** on the same page. If you only need a break, stop the engine and turn off **Start when DSH opens**.
