# Verification and acceptance

Performed on Apple Silicon macOS (`27.2.1`, build `26B131`) with Apple Command Line Tools (`27.2.0.0.1792721180`, Apple Swift `6.4.2`, Swift 5 language mode) and `MacOSX26.5.sdk` (selected automatically by `Scripts/build-app.sh` because standalone Command Line Tools omits `SwiftUIMacros` required by `MacOSX27.2.sdk`):
- `swift test` (via Swift Testing, 3 tests in `CoreTests`: `testFaceMath`, `testAIRequest`, `testProviderParsing`): all 3 tests passed.
- `./Scripts/build-app.sh`: compiled `MacNexus` (`arm64`, Release configuration), validated `Config/Info.plist`, ad-hoc signed and verified `dist/Mac Nexus.app`.
- App launch (`open "dist/Mac Nexus.app"`): process launched cleanly (`com.macnexus.app`, Foreground, dashboard window + MenuBarExtra active, no crash reports).

Not yet interactively/hardware tested: camera capture, Core ML face embedding inference, native Share/AirDrop sheets, Spotify/Music AppleScript Automation, Accessibility window tiling, live external AI provider API calls, and BrowserExtension in Chrome.

Previously performed in source-generation environment (Linux): browser JavaScript syntax check and Info.plist/manifest JSON validation.

On Mac, run `swift test` (with full Xcode, or with `SDKROOT` + CLT testing `-plugin-path` when using standalone CLT), then `./Scripts/build-app.sh` and `open "dist/Mac Nexus.app"`. Follow README smoke tests. Check denied/revoked permissions, no Spotify installed, missing file, unavailable AirDrop, sleep/wake, no battery, and network failures. Check camera off after leaving Face; inspect camera indicator. Check no prompt goes to network before consent. Browser extension: load unpacked, deny host permission, allow one site, try two permitted media tabs, verify separate entries, play/pause, slider, pause all. It is not connected to the native app. Use harmless sample data and don't authorize real credential operations. Production: add real SDK CI, static analysis, integration tests, signing/notarization and performance measurements.
