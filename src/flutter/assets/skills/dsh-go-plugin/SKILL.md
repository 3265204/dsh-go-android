---
# dsh-go:managed — remove this marker to keep your own edits.
name: dsh-go-plugin
description: DSH for Android plugin compatibility guidance. For creating plugins use the upstream cordis-plugin-development skill.
whenToUse: The user wants a plugin to work in regular DeepSeek Harness or asks about moving an older native plugin using the dshGo API.
---

# Use a standard DSH bundle

Use the upstream `cordis-plugin-development` skill. Create a Cordis bundle using `dsh.bundle` and a compatible `engines.dsh` in package.json. Verify it on plain DSH. If it needs a UI, use the official DSH Web client interfaces. DSH for Android opens the installed package in DSH Web; it does not mount a package's native Go controls.

Do not add a `dshGo` manifest, use `ctx.dshGo`, or depend on DSH for Android to run the core. Ignore any old templates or checker files still present from an earlier version of this skill. For a migration keep the existing plugin and its data until the standard replacement has been verified. Do not install or publish without the user's instruction.
