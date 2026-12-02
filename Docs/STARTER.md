# Mac Nexus · v0.1.0 starter

A native, Apple-Silicon-first macOS enhancement suite using SwiftUI, AppKit and Swift Package Manager. This is source code, not a notarized installer or completed product. All 15 product modules are wired into one dashboard and shared state; maturity differs by module. Read `AGENTS.md` before using an AI coding agent and `PROJECT_STRUCTURE.md` for the file map.

## Run on your Mac

Requirements: macOS 15 or later, Apple Silicon recommended, and **full Xcode 16 or newer** (recommended). Full Xcode provides the `SwiftUIMacros` compiler plugin required by macOS 27+ SDKs (`@State` macro in `SwiftUICore`) as well as `XCTest.framework`.

If only **standalone Apple Command Line Tools** are installed (no `Xcode.app`):
- Defaulting to a macOS 27+ SDK (e.g., `MacOSX27.2.sdk`) fails with `plugin for module 'SwiftUIMacros' not found`.
- `./Scripts/build-app.sh` includes a toolchain/SDK compatibility check and automatically falls back to an installed compatible SDK (such as `MacOSX26.5.sdk`) when `SwiftUIMacros` is unavailable.
- Running tests with standalone Command Line Tools uses Swift Testing (`Testing.framework`) and requires pointing to a compatible SDK and the CLT testing plugin directory:

```bash
SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk \
  swift test -Xswiftc -plugin-path -Xswiftc /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing
```

Build and launch:

```bash
cd ~/Downloads/MacNexus
xcodebuild -version || xcode-select -p
swift --version
./Scripts/build-app.sh
open "dist/Mac Nexus.app"
```

If Xcode is installed but the command-line developer directory is incorrect, use Xcode > Settings > Locations > Command Line Tools. If script permissions were lost during extraction, run `bash Scripts/build-app.sh`. To inspect in Xcode: `open Package.swift`. To run tests on a Mac: `swift test`. Prefer launching the bundled `.app` rather than `swift run`, because camera and Automation permissions depend on a proper Info.plist and application identity. Build script uses local ad-hoc signing; it does not notarize or install the app. Rebuilds may require granting permissions again. Do not disable SIP or Gatekeeper.

## Quick smoke test

1. Dashboard opens; select all sidebar modules. Power profiles adjust polling, not hardware power limits.
2. Nexus Shelf: add a harmless sample file, select it, invoke AirDrop or Share…; cancel the system sheet or complete with a consenting recipient. Remove the reference and confirm original file remains. Restart to check persistence.
3. Nexus Island: Toggle Island; try Shelf, Media, System tabs and close.
4. Nexus Media: open Spotify or Music, play a track, refresh, approve Automation if requested, test controls.
5. Nexus Face: start camera with consent, detect a face, stop. Optionally use a compatible trusted embedding model (see `Docs/FACE_MODEL.md`). Do not use this prototype to secure credentials.
6. Nexus AI: choose provider and current model identifier, save your own API key in Keychain, consent and send a harmless prompt. A consumer subscription is not an API key. Ollama is optional, and works only if its local server/model is already installed. Siri opens Shortcuts and includes an example App Intent; registration is not guaranteed in SwiftPM packaging.
7. Nexus Space: activate a regular app, return to Nexus, grant Accessibility and try tiling. Test with a noncritical window.
8. Nexus Clip: copy sample text, capture explicitly, clear. Nexus Files: choose a test folder. Nexus Terminal: run fixed read-only commands.

## Browser MultiPlayer

Open Chrome or a compatible Chromium browser, go to `chrome://extensions`, turn on Developer mode, choose Load unpacked and select `BrowserExtension/`. Open a media page, click the extension icon, allow the current site, and scan. It lists permitted HTML audio/video elements across tabs and frames, with playback/volume controls. It is **standalone**; no native messaging bridge yet. Safari extension packaging, DRM, dynamic DOM identity, and tab-to-native synchronization are outstanding. Host grants remain in browser settings until revoked.

## Non-goals and limits

No fingerprint feature, third-party passkey provider, Android support, or Apple credential interception. Apple Passwords stays the system provider; a standard webcam cannot authorize Apple's native biometric/passkey prompts. No bundled AI credentials or models. The audio mixer is a development surface, not a functioning mixer. Do not infer completion from a sidebar entry.

See `Docs/FEATURE_STATUS.md`, `Docs/ARCHITECTURE.md`, `Docs/TESTING.md` and `Docs/FACE_MODEL.md` for details.
