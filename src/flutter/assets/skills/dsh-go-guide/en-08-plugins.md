# Plugins

Plugins are standard DSH bundles that run on the current engine. Manage installed packages on the phone and use each plugin's own UI in DSH Web.

<!-- nav: commonSettings,hubPlugins -->
`Settings › Plugins`  [Open](dshgo://open/plugins)

- **Installed**: view, toggle, or uninstall packages. Open a plugin and choose **Open plugin home** to use or configure it in DSH Web.
- **Plugin market**: opens DSH Web's **Discover** tab. If there is no Discover tab, enable **Custom plugin indexes** under Experimental plugins in DSH. DSH does not preconfigure an index. Add a trusted HTTPS source, then review and confirm the package to install.

### Import from a local file (Android only)

**Import from local file** appears at the top of the **Installed** tab when you’re connected to the local engine on Android and plugin installation is allowed.

1. Tap the button and choose a `.tgz` file made with `npm pack`. The package’s `package.json` must declare `dsh.bundle`. ZIP files and folders aren’t supported. The limit is 32 MB compressed and 128 MB unpacked.
2. Check the package name, version, and source. Tap **Install** only if you trust the package. The plugin code will run in the local engine on this phone. If a plugin with the same name is already installed, the import is rejected rather than overwriting it.

## Turn on or off, settings, update and uninstall

- **Toggle or uninstall** in the installed list or the bundle details. DSH's built-in components usually only support toggling.
- **Use, configure, or update** a plugin from its home in DSH Web.
- Third-party panels, composer capsules, and menu items are not loaded into the native interface. Existing packages and their data are not removed.
- Plugins can't be installed or uninstalled in Safe mode.

## Connectors & MCP

<!-- nav: commonSettings,hubPlugins -->
`Settings › Plugins`  [Open](dshgo://open/plugins)

Open **Connectors & MCP** from the **Installed** tab to view accounts signed in to official connectors (such as Feishu, DingTalk, or Notion) alongside MCP servers running on the current host (connected tool count, connecting, needs authorization, missing credentials, stopped, or failed). Use **More actions** to **Test connection** or **Restart** a server; turning official connectors themselves on or off stays under the **DSH official** plugin group.

<!-- nav: commonSettings,mediaSettingsTitle -->
`Settings › Images and video`  [Open](dshgo://open/media)

Image and video settings still use a compatible plugin when it is present. Otherwise open DSH Discover from the plugin market and choose a compatible package.
