# Build and export

Checked with Xcode 26.6 and Xcode 27 beta on macOS 26.

## Targets and settings

- `OpenInTerminal.xcworkspace` holds three projects: `OpenInTerminal.xcodeproj`, `OpenInTerminal-Lite/OpenInTerminal-Lite.xcodeproj` and `OpenInEditor-Lite/OpenInEditor-Lite.xcodeproj`.
- `OpenInTerminal.xcodeproj` has four targets: the host app `OpenInTerminal`, `OpenInTerminalFinderExtension`, the `OpenInTerminalCore` framework and the login-item app `OpenInTerminalHelper`.
- All configurations in the three projects target macOS 12.0. Info.plists use `$(MACOSX_DEPLOYMENT_TARGET)`.
- ShortcutRecorder 3.4.0 (Swift package) declares `.macOS(.v10_11)`. Xcode 26.6 builds it for 10.13. Xcode 27 beta (27A5228h) builds it for 12.0. Neither toolchain reports a deployment warning.
- Two known deprecation warnings remain: `allowedFileTypes` and `launchApplication`.
- The workspace has no test targets. See [testing.md](testing.md).

## Builds

- Build the schemes `OpenInTerminal`, `OpenInTerminal-Lite` and `OpenInEditor-Lite` with `CODE_SIGNING_ALLOWED=NO`.
- Use a private DerivedData path (`-derivedDataPath`) and a scratch folder for each check.
- Each scheme's `clean` removes earlier products in the same DerivedData. Inspect each build before you clean again.
- To keep all products, build without `clean`, or inspect `export/` from `./build-unsigned.sh`.
- Select Xcode per command with `DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer`. Do not change `xcode-select`.
- `xcodebuild` creates `OpenInTerminal.xcworkspace/xcshareddata/swiftpm/`. Git ignores it.
- "Metadata extraction skipped, no AppIntents.framework dependency found" is a tool notice. Do not count it as a code warning.

### Compare warnings with a baseline

1. Copy the baseline tree: `git archive <branch> | tar -x -C <scratch dir>`.
2. Build the baseline with its own DerivedData.
3. Compare its warnings with your build. The baseline has the two deprecations above.

## Export checks

`./build-unsigned.sh` builds Release, signs ad hoc and copies the apps to `export/`. `./build-signed.sh` does the same with a Developer ID and notarizes. After an export, check:

- `codesign --verify --deep --strict <app>` passes for all three apps.
- `LSMinimumSystemVersion` is 12.0 in every app and extension.
- `xcrun vtool -show-build <binary>` shows `minos 12.0`. Exported binaries are universal (x86_64 and arm64).
- Bundle IDs did not change. No bundle has an App Group entitlement.
- The host has Apple Events entitlements. The extension also has the sandbox and user-selected read-only file access.
- The release scripts embed the Helper in `Contents/Library/LoginItems` and sign it without entitlements. Debug builds do not embed it.
- Remove only the outputs that your run created.
