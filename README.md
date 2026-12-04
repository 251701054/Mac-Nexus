# Mac Nexus

Mac Nexus is a native macOS notch workspace built with SwiftUI and AppKit. It brings playback, file sharing, app launching, clipboard history, and system information to a panel at the top of the screen. The desktop app uses the Not Boring Notch host and embeds Mac Nexus modules in the **Nexus** tab.

> **Development status:** The checked-in Xcode project and several Swift files contain unresolved merge markers. Xcode currently rejects the project before compilation. The commands below describe the build workflow once those conflicts are resolved. Feature descriptions reflect the source, and interactive behavior still needs verification on a fresh build.

## Features and implementation status

| Area | What the source includes | Current limits |
| --- | --- | --- |
| Notch workspace | The host handles the notch panel, gestures, display placement, and Settings window. Home, Shelf, Launcher, Inbox, Stats, and Clipboard are host surfaces. The Nexus tab opens the embedded module workspace. | Multi-display behavior, full-screen transitions, and accessibility need interactive testing. |
| Playback and browser media | Home exposes playback controls. The repository has Apple Music, Spotify, VLC, and QuickTime adapter code, plus a Chromium extension and native messaging bridge for webpage media. The extension can also offer local controls on permitted sites. | The media store has unresolved conflicts. Player capabilities vary, native scripting can require macOS Automation permission, and browser pairing and multi-session routing need end-to-end testing. Safari integration is pending. |
| Files, Shelf, and sharing | Choose a folder, filter its immediate contents, open files, or send them to the host Shelf. The host and Nexus have separate shelf storage. Nexus also contains file references, Quick Look, drag-out, and native sharing code. AirDrop availability depends on macOS. | Legacy shelf migration and cross-shelf behavior need verification. Removing a shelf entry is designed to preserve its original file. |
| Clipboard | A dedicated host tab exposes recent clipboard history. The store has in-memory history and copy and clear actions. | Capture behavior differs across unresolved changes in the clipboard store. Persistent clipboard history is absent. |
| System and power | Stats and Nexus system views surface machine information. Energy reads battery and charging status. Power profiles change the monitoring interval. | Power profiles provide no CPU or GPU limits or charging control. Hardware metrics still need a public API review for distribution. |
| Camera and privacy | Nexus Face has explicit camera controls, Vision face detection, and an optional Core ML comparison path. Shield exposes camera status and controls for stopping capture and clearing the face reference. | Recognition needs a suitable model and validation. macOS retains control of system sign-in, Apple Passwords, and passkey authorization. |
| Window layout and Apple devices | Space includes Accessibility-based left and right window tiling. Connect provides Apple Continuity information and an AirDrop entry point. | Saved layouts, broader device telemetry, and multi-display tiling validation are pending. |
| Audio, AI, and automation | Audio surfaces information from supported media sessions. The tree retains AI provider, Quick Actions, and read-only diagnostics code. | Per-app gain, EQ, and routing are unimplemented. AI, Quick Actions, and Terminal routing differ across unresolved changes, so their availability in the desktop UI is unverified. |

## Requirements

- macOS **15 or later** is the deployment target. Apple Silicon is the primary development target.
- For the desktop build, use full Xcode with the **macOS 26 SDK or newer**. Xcode must be the active developer tools installation. Standalone Command Line Tools alone are insufficient.
- The desktop project resolves Swift package dependencies from GitHub. Initial dependency resolution requires network access.
- Optional features may need camera, Automation, Accessibility, system audio recording, or browser site permissions when enabled.

## Download the source

Clone the configured repository using Git.

```bash
git clone https://github.com/251701054/Mac-Nexus.git
cd Mac-Nexus
```

To download the `main` branch as a ZIP in a directory where it has not already been extracted, use:

```bash
curl --fail --location --output Mac-Nexus-main.zip \
  https://codeload.github.com/251701054/Mac-Nexus/zip/refs/heads/main &&
unzip Mac-Nexus-main.zip &&
cd Mac-Nexus-main
```

## Build and run

Once the source conflicts are resolved, run these commands from the repository root.

```bash
xcodebuild -version
xcrun --sdk macosx --show-sdk-version
bash Scripts/build-app.sh && open "dist/Mac Nexus.app"
```

The script builds the `NotBoringNotch` scheme in Release mode, applies and verifies a local ad-hoc signature, and replaces `dist/Mac Nexus.app` after a successful build. The `&&` launches the app only if the build succeeds. A bundle already in `dist/` may be from an earlier build. The script produces a local development bundle. Distribution signing and notarization remain separate work.

To build interactively, open the Xcode project, select **NotBoringNotch** and **My Mac**, then choose **Product → Run**.

```bash
open NotchApp/NotBoringNotch.xcodeproj
```

Run the module tests with:

```bash
swift test
```

The root package exposes the `MacNexusModules` library. The desktop entry point lives in the Xcode project, and the earlier standalone entry point is excluded from the package. The Swift source and test conflicts also need to be resolved before the unit test suite can pass.

## Project structure

| Path | Purpose |
| --- | --- |
| [`NotchApp/`](NotchApp/) | Desktop Xcode project, notch UI, Settings, XPC helper, and host tests |
| [`Package.swift`](Package.swift) | Swift package manifest for the embedded modules and their tests |
| [`Sources/MacNexus/App/`](Sources/MacNexus/App/) | Embedded Nexus workspace and settings, plus earlier standalone UI source |
| [`Sources/MacNexus/Core/`](Sources/MacNexus/Core/) | Shared state, routing metadata, and Keychain support |
| [`Sources/MacNexus/Modules/`](Sources/MacNexus/Modules/) | Playback, files, camera, system, and other module implementations |
| [`BrowserExtension/`](BrowserExtension/) | Unpacked Chromium extension with webpage controls and optional native messaging |
| [`Tests/MacNexusTests/`](Tests/MacNexusTests/) | Module unit tests |
| [`Scripts/build-app.sh`](Scripts/build-app.sh) | Local Release build and bundle staging |
| [`Docs/`](Docs/) | Development notes, including historical architecture and test results |

## Credits and licenses

The desktop host is based on the Not Boring Notch source snapshot from AllenReder at commit `470a12055a91da48fc0c311bfab1a91bb358348b`. See the [upstream snapshot](https://github.com/AllenReder/not-boring-notch/tree/470a12055a91da48fc0c311bfab1a91bb358348b), [host GPLv3 license](NotchApp/LICENSE), and [third-party notices](NotchApp/THIRD_PARTY_LICENSES).
