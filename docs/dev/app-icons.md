# App icons

Checked with macOS 26.5.2 and 26.6, Xcode 26.6 and Xcode 27 beta (27A5228h). Menu icons for supported apps are in [supported-apps.md](supported-apps.md).

## Icon sources

- Only the main app builds `OpenInTerminal/AppIcon.icon`. Keep it in the main app's Resources phase.
- The main app has no `AppIcon.appiconset`. Commit 6cc4541 removed it.
- Do not add `AppIcon.icon` to the Finder extension, Core, Helper or Lite targets. On macOS 26.6, it causes the inactive-window toolbar corruption of #283.
- A built `.icon` adds `ISAppearanceTintable` to the whole Assets.car of its target.
- The Lite apps use `Assets.xcassets/AppIcon.appiconset` for their app icon and Finder toolbar button.
- The Lite apps use the thin glyph icon. On macOS 26, it gets a system squircle.
- The Lite `AppIcon.icon` folders are source artwork. Keep them outside all build phases.
- The main app's toolbar uses the template image `Icon` in `OpenInTerminalFinderExtension/FinderAssets.xcassets`.
- The Helper's `Assets.xcassets/AppIcon.appiconset` is empty. The Helper has no icon.
- Lite also builds the shared `Icons.xcassets`. Its `context_menu_icon_*` images normally add `NSAppearanceNameDarkAqua` to Assets.car.

### Tile icons for Lite (not merged)

- Branch `feature/lite-tile-icons` (commit 3657ea8) keeps a white tile icon for the Lite apps.
- It uses tile PNGs in the 128, 256 and 512 pt slots, at 1x and 2x.
- Keep its 16 and 32 pt slots empty. Small tiles fail in dark mode.

## macOS 26 and appiconset icons

- IconServices treats appiconset icons as legacy icons, through `ISFallbackIconFactory`.
- In light mode, `ISFallbackIconFill` keeps an opaque tile on the macOS grid. Lighting can lighten and emboss its glyph.
- A transparent glyph gets a gray squircle in light mode and a dark gray squircle in dark mode.
- `ISFallbackIconDarkSegmented` makes a dark icon for each image size. White tiles can fail at 16 and 32 px, sometimes at 64 px.
- A failed size shows the light tile in dark mode. At 16 pt@1x, it can show a broken blob.
- With only the 128–512 pt slots, macOS scales larger dark results down. On macOS 12–15, small sizes also come from the 128 px image.
- actool 26.6 and 27 beta silently drop `"appearances" : [{"appearance":"luminosity","value":"dark"}]` on `mac` idiom images.
- A `universal`/`platform: macos` single-size entry produces no Assets.car.
- So these appiconsets cannot supply a separate dark macOS icon.

## Export and inspect icons

`ictool` is at `/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool`.

```sh
ictool AppIcon.icon --export-image --output-file out.png --platform macOS --rendition Default --width 512 --height 512 --scale 2
```

- Renditions: Default, Dark, TintedLight, TintedDark, ClearLight and ClearDark.
- This command exports a full-bleed 1024 px, Display P3, 16-bit image with the macOS 26 corner shape.

Xcode's fallback for older macOS is in Assets.car, not in the `.icns`:

- At 1024 px, its tile is 824 px at (100,100).
- It uses `RoundedRectangle(cornerRadius: 185.4, style: .continuous)`, with a shadow near blur 36, offset y=8, black 24%.
- Below 512 px, tiles are slightly larger. For example, the tile is 28 px at 32 px.

To inspect a built app:

- Inspect the catalog with `xcrun assetutil --info <bundle>/Contents/Resources/Assets.car`. Check `Appearances`, `Name` and `AssetType`.
- Read the displayed icon with `NSWorkspace.shared.icon(forFile:)`. When you draw its NSImage, it ignores `NSAppearance`.
- For dark renders, get `ISIcon` with `rep.value(forKey: "icon")`. Create `ISImageDescriptor` with `initWithSize:scale:` and `setAppearance:` (0=light, 1=dark).
- Call the private `getCGImageForImageDescriptor:completion:`. Synchronous calls and `setIgnoreCache:` return a placeholder.
- A test bundle needs `CFBundleExecutable`. Without it, its icon gets a "cannot run" badge.
- Extract the `.icns` with `iconutil -c iconset AppIcon.icns`. Debug and Release normally include only 16 and 128 pt, at 1x and 2x.
- All sizes stay in Assets.car. `ASSETCATALOG_COMPILER_STANDALONE_ICON_BEHAVIOR = all` adds all ten sizes to the `.icns`.
