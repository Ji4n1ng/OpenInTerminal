# Preferences and migration

The user-facing summary is in [README-Config.md § Where Preferences Are Saved](../../Resources/README-Config.md#where-preferences-are-saved). This file gives the code rules. The code is `SharedPreferences` in `OpenInTerminalCore/Defaults.swift`.

## Domains

- The host saves settings in its own domain, `wang.jianing.app.OpenInTerminal` (since PR #293).
- The Finder extension reads a snapshot: `~/Library/Application Scripts/wang.jianing.app.OpenInTerminal.OpenInTerminalFinderExtension/shared-settings.plist`.
- Releases through 2.3.9 used the App Group suite `group.wang.jianing.app.OpenInTerminal`.
- With the App Group entitlement, cfprefsd stored that suite in `~/Library/Group Containers/group.wang.jianing.app.OpenInTerminal/Library/Preferences/group.wang.jianing.app.OpenInTerminal.plist`.
- Without that entitlement, `UserDefaults(suiteName:)` reads `~/Library/Preferences/` and returns an empty domain (checked on macOS 26.5.2).

## Migration

- The host is not sandboxed. It reads the old container plist directly.
- Suite values take priority over container values. Migration fills only missing host keys. It keeps the old data.
- If the container exists but cannot be read, `LegacyPreferencesMigrated` stays unset. The next launch tries again.
- A missing or corrupt container completes the migration. Reset also sets the marker, so old settings stay cleared.
- `firstSetup()` writes defaults after a failed read. A retry cannot replace those values, including terminal and editor. PR #299 proposes a fix.
- On macOS 15 and later, the read of the old container can show "would like to access data from other apps". Apple describes this in "Accessing app group containers in your existing macOS app".

## Snapshot

- The host writes the snapshot at launch and after each change of its defaults.
- It writes a temporary file with mode 0600 from creation, then renames it over the snapshot.
- Only the keys in `sharedKeys` (extension settings) enter the snapshot. Shortcuts and launch-at-login stay in the host.
- The extension reads a fresh snapshot each time, including deletions and resets. If data is missing, it falls back to Terminal and TextEdit.
- The extension sees nothing until the host runs once after an install or update.

## Tests

Run `Tests/SharedPreferences/run.sh` to check migration and sharing. See [testing.md](testing.md) for the test plist cleanup.
