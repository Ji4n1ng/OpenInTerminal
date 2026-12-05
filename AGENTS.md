# OpenInTerminal

A macOS Finder toolbar app that opens the current folder in a terminal or an editor. The repo ships three apps: OpenInTerminal, OpenInTerminal-Lite and OpenInEditor-Lite. What they do and how to install them: [README.md](README.md) and [Resources/README-Config.md](Resources/README-Config.md).

## Layout

- `OpenInTerminal.xcworkspace`: opens the three Xcode projects below.
- `OpenInTerminal.xcodeproj`: the full app. Swift package: ShortcutRecorder.
  - `OpenInTerminal/`: host app (status bar menu, preferences, shortcuts). `Icons.xcassets` holds the menu icons of supported apps.
  - `OpenInTerminalFinderExtension/`: Finder Sync extension (toolbar button and context menu).
  - `OpenInTerminalCore/`: shared framework (`SupportedApps`, `FinderManager`, `Defaults`, `ScriptManager`).
  - `OpenInTerminalHelper/`: login-item app for launch at login.
- `OpenInTerminal-Lite/`, `OpenInEditor-Lite/`: the Lite apps, one Xcode project each.
- `Tests/SharedPreferences/`: preference migration and sharing checks.
- `Resources/`: README translations, configuration guide, images.
- `build-unsigned.sh`, `build-signed.sh`: build all three apps into `export/`.
- `.claude/skills/release/`: release steps (GitHub releases, Homebrew casks).

## Build and test

- Build: `./build-unsigned.sh` (ad-hoc signed apps in `export/`). Or `xcodebuild -workspace OpenInTerminal.xcworkspace -scheme <OpenInTerminal|OpenInTerminal-Lite|OpenInEditor-Lite> CODE_SIGNING_ALLOWED=NO build`. Details: [docs/dev/build.md](docs/dev/build.md).
- Test: `Tests/SharedPreferences/run.sh`. The workspace has no test targets. Details: [docs/dev/testing.md](docs/dev/testing.md).
- A Debug build of the host shares the real app's settings. Do not run its UI on a Mac in use without asking its owner.

## Docs

Facts about this code (layout, build, tests, pitfalls) go in `docs/dev/`, in the same commit as the code. Update the matching file first. Add a new file to this list.

- `docs/dev/build.md`: targets, build settings, builds, warnings, export checks
- `docs/dev/testing.md`: test script, leftover test plists, Core probes, shortcuts
- `docs/dev/preferences.md`: preference domains, legacy migration, Finder snapshot
- `docs/dev/app-icons.md`: app and toolbar icons, macOS 26 icon behavior, icon tools
- `docs/dev/supported-apps.md`: app detection, bundle IDs, menu icons, Obsidian CLI
