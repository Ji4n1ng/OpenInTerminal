# Supported apps

`SupportedApps` in `OpenInTerminalCore/SupportedApps.swift` lists each app with its `name` and `bundleId`. The user-facing list is in [README.md](../../README.md).

## App detection

- `FinderManager.getAllInstalledApps()` asks LaunchServices for each `SupportedApps.bundleId`. Then it scans the application folders by name.
- These apps have a wrong or empty bundle ID: Xcode, Alacritty, Warp, Sublime Text 4, GitHub Desktop, Fork, CotEditor, Zed and Android Studio. For them, detection depends on the folder scan by name.
- `brew info --cask --json=v2 <token>` can show the real IDs in its `zap` or `uninstall quit` entries.
- `App ==` compares `bundleId`, and custom menus store it. Check compatibility before you change an ID.

## Menu icons

- `OpenInTerminal/Icons.xcassets/<App name>.imageset` supplies menu icons to the host, the extension, both Lite apps and Core.
- Asset lookup is case-sensitive. The image set name must match `SupportedApps.name` exactly. For example, `Hyper` cannot find `hyper.imageset`.
- To check a built app, first call `_ = NSApplication.shared`. Then call `Bundle(path: "<App>.app")!.image(forResource: "<Name>")`.
- The Mac file system is case-insensitive. Rename in two steps: `git mv a.imageset a.tmp && git mv a.tmp A.imageset`.
- After a merge with a case-only rename, check both `git ls-files` and `ls`.

## Obsidian CLI

Checked in the app code of Obsidian 1.14.5.

- The bundled CLI is `Obsidian.app/Contents/MacOS/obsidian-cli`.
- Registration links `/usr/local/bin/obsidian` to it.
- The CLI can launch Obsidian. Running it on a user's Mac can open the app.
- `obsidian file` prints tab-separated fields: `path\t<vault-relative path>`, `name\t...`, `extension\t...`, `size\t...`.
- `obsidian vault info=path` prints the absolute path of the active vault.
- When the working directory of the CLI is a vault, the CLI selects that vault.
