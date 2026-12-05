# Testing

The workspace has no test targets. Use the script below and small probes.

## Do not change real settings

- A Debug build of the host uses the same preferences domain as the installed app, which is usually running. Running its UI changes the real settings. See [preferences.md](preferences.md) for the domains.
- `logw` writes to the real app log. In a probe, set `Log.logger.directory` to a scratch folder first.

## Shared preferences script

- `Tests/SharedPreferences/run.sh` compiles `Constants.swift`, `Defaults.swift` and `main.swift` with `xcrun swiftc`, then runs the checks for migration and sharing.
- `DEVELOPER_DIR` also selects the Swift toolchain of this script.

### Leftover test plists

- cfprefsd can write empty test plists up to about 10 seconds after the test exits.
- A shell trap cannot remove them reliably. `CFPreferencesAppSynchronize` does not force the write.
- Wait more than 15 seconds before you remove leftover test plists.
- Make sure each one is empty (`{ }`) and comes from your test.
- The script's plists are `~/Library/Preferences/OpenInTerminal-tests-oit-preferences.*`.

## Probes against OpenInTerminalCore

- Build any scheme. Link a probe to the Debug framework:
  `swiftc main.swift -F <dd>/Build/Products/Debug -framework OpenInTerminalCore -Xlinker -rpath -Xlinker <dd>/Build/Products/Debug`.
- Debug sets `ENABLE_TESTABILITY = YES`, so `@testable import OpenInTerminalCore` works.
- A copied test harness does not test the app directly. When the source changes, refresh the copied code.

## Shortcuts

- Use a SwiftPM package with a path dependency on `<dd>/SourcePackages/checkouts/ShortcutRecorder`.
- Use `UserDefaults(suiteName: "<unique test name>")`. Remove its plist after the test, with the delay above.
- Do not create `RecorderControl` in a command-line tool. Its style resources are missing, so it fails with "Missing sr-mojave-info".
- Store `shortcut.dictionaryRepresentation` in the key, as the recorder binding does. Then check `GlobalShortcutMonitor.shared.shortcuts`.
