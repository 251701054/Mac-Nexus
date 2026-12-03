# Verification and acceptance

Performed on Apple Silicon macOS (`27.2.1`, build `26B131`) with Apple Command Line Tools (`27.2.0.0.1792721180`, Apple Swift `6.4.2`, Swift 5 language mode) and `MacOSX26.5.sdk` (selected automatically by `Scripts/build-app.sh` because standalone Command Line Tools omits `SwiftUIMacros` required by `MacOSX27.2.sdk`):
- `swift test` (via Swift Testing, 3 tests in `CoreTests`: `testFaceMath`, `testAIRequest`, `testProviderParsing`): all 3 tests passed.
- `./Scripts/build-app.sh`: compiled `MacNexus` (`arm64`, Release configuration), validated `Config/Info.plist`, ad-hoc signed and verified `dist/Mac Nexus.app`.
- App launch (`open "dist/Mac Nexus.app"`): process launched cleanly (`com.macnexus.app`, Foreground, dashboard window + MenuBarExtra active, no crash reports).

Not yet interactively/hardware tested: camera capture, Core ML face embedding inference, native Share/AirDrop sheets, Spotify/Music AppleScript Automation, Accessibility window tiling, live external AI provider API calls, and BrowserExtension in Chrome.

Previously performed in source-generation environment (Linux): browser JavaScript syntax check and Info.plist/manifest JSON validation.

<<<<<<< HEAD
On Mac, run `swift test` (with full Xcode, or with `SDKROOT` + CLT testing `-plugin-path` when using standalone CLT), then `./Scripts/build-app.sh` and `open "dist/Mac Nexus.app"`. Follow README smoke tests. Check denied/revoked permissions, no Spotify installed, missing file, unavailable AirDrop, sleep/wake, no battery, and network failures. Check camera off after leaving Face; inspect camera indicator. Check no prompt goes to network before consent. Browser extension: load unpacked, deny host permission, allow one site, try two permitted media tabs, verify separate entries, play/pause, slider, pause all. It is not connected to the native app. Use harmless sample data and don't authorize real credential operations. Production: add real SDK CI, static analysis, integration tests, signing/notarization and performance measurements.
=======
On Mac, run `swift test` (with full Xcode, or with `SDKROOT` + CLT testing `-plugin-path` when using standalone CLT), then `./Scripts/build-app.sh` and `open "dist/Mac Nexus.app"`. Follow README smoke tests. Check denied/revoked permissions, no Spotify installed, missing file, unavailable AirDrop, sleep/wake, no battery, and network failures. Check camera off after leaving Face; inspect camera indicator. Check no prompt goes to network before consent. Browser extension: load unpacked, deny host permission, allow one site, try two permitted media tabs, verify separate entries, play/pause, slider, pause all. Use harmless sample data and don't authorize real credential operations. Production: add real SDK CI, static analysis, integration tests, signing/notarization and performance measurements.

On a notched display, enable Shelf, Stats, and battery, open the island and select every navigation icon. Check that the camera gap stays clear. Repeat on an external display and after changing display scaling with the island open. If the controls exceed the available width, scroll the row and select its last item.

For native media, start a track in Apple Music and a local video in QuickTime. In Home → Media, select Connect Players and allow Automation for both apps. Confirm both sessions update automatically. Pause, seek and adjust volume in each row and verify the other player is unaffected. Deny Automation for a player and check that the remaining sessions still appear.

For Chrome, reload the unpacked extension, install the native host from Home → Media → Connect Chrome, and connect from the extension. Grant access to the test sites. Play media in two permitted tabs and verify that each row controls its own player. Try two media elements in one tab, then close a tab and disconnect the extension to verify that stale sessions disappear. The automated bridge test checks separate browser connections, element routing and disconnect cleanup.

In Home → Media, enable Audio-reactive timeline and grant macOS system audio recording access. Check quiet and loud passages, then pause and close Home to verify the tap stops. Repeat with Reduce Motion and denied permission. The meter test uses synthetic tones to exercise level, bass and decay without system audio permission.

In Home, drag playback progress and check that the playhead follows the pointer and seeks on release. Drag a session’s volume in the Media popover and check for a steady thumb while the player reports its new volume. Play a playlist in Spotify and Apple Music to test shuffle. Check that Apple Music’s heart follows the current track’s Favorites state. In Spotify, explicitly allow Accessibility on the first heart click, then check Liked Songs after the shortcut runs.
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
