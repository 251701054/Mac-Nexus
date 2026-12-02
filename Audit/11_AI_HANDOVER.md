# Mac Nexus — AI Coding Agent Handover

## 1. Project Purpose & Constraints

Mac Nexus (`v0.1.0`) is a native Apple-Silicon-first macOS 15+ enhancement suite built with **Swift 5 mode, SwiftUI, AppKit, and SwiftPM**. Preserve all 15 modules, keep facial recognition as the only custom biometric modality (no fingerprint UI), keep Apple Passwords/passkeys strictly under macOS control, exclude Android completely, and never fabricate metrics or bypass macOS security protections.

---

## 2. Current Implementation & Architecture

- **Entry Point**: [MacNexusApp.swift](file:///Users/shivasankar/Documents/GIT%20HUB/MacNexus/Sources/MacNexus/App/MacNexusApp.swift) owns `@StateObject private var state = NexusState()` and renders `DashboardView` + `MenuBarExtra`.
- **Central State**: [NexusState.swift](file:///Users/shivasankar/Documents/GIT%20HUB/MacNexus/Sources/MacNexus/Core/NexusState.swift) owns single shared instances of `ShelfStore`, `ClipboardStore`, `MediaStore`, `AIStore`, `FaceStore`, `SystemStore`, `WindowStore`, and `IslandController`.
- **Module Dispatch**: [Module.swift](file:///Users/shivasankar/Documents/GIT%20HUB/MacNexus/Sources/MacNexus/Core/Module.swift) defines all 15 `NexusModule` cases; [DashboardView.swift](file:///Users/shivasankar/Documents/GIT%20HUB/MacNexus/Sources/MacNexus/App/DashboardView.swift) maps `state.selection` to views.
- **Standalone Browser Extension**: `BrowserExtension/` (`manifest.json`, `popup.html`, `popup.js`) is a working Chrome MV3 HTML5 tab controller, **not yet connected** to native `MediaStore`.

---

## 3. Build & Test Instructions (Current Machine & CI)

- **Xcode vs Standalone CLT**: This machine runs `macOS 27.2.1` (`Mac17,4`, Apple M5, 16 GB) with **standalone Command Line Tools** (`27.2.0.0.1792721180`, Swift `6.4.2`) and no `Xcode.app`.
  - `MacOSX27.2.sdk` defines `@State` via `SwiftUIMacros`, which is missing in standalone CLT.
  - [Scripts/build-app.sh](file:///Users/shivasankar/Documents/GIT%20HUB/MacNexus/Scripts/build-app.sh) checks toolchain compatibility and automatically selects `MacOSX26.5.sdk` under standalone CLT.
- **Build Bundle**: `./Scripts/build-app.sh` -> produces ad-hoc signed `dist/Mac Nexus.app`.
- **Run Tests under CLT**:
  ```bash
  SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk \
    swift test -Xswiftc -plugin-path -Xswiftc /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing
  ```

---

## 4. Known Bugs & Technical Restrictions

- **High-Priority Engineering Bugs**:
  1. `FaceStore` runs `AVCaptureSession.startRunning()`, `CIContext`, and Vision/CoreML synchronously on `@MainActor`; no model is bundled and no liveness/calibration exists.
  2. `KeychainStore` omits `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`.
  3. `ShelfStore` persists raw URLs instead of security-scoped bookmarks.
  4. `IslandController` ignores `NSScreen.auxiliaryTopLeftArea`/`auxiliaryTopRightArea`, has no compact state, no hover/drag triggers, and no animations.
  5. `MediaStore` uses a single global `busy` flag, manual refresh only, and no browser native messaging bridge.
  6. `AudioView` is UI-only (`AudioHardwareCreateProcessTap` not yet implemented).
  7. `TerminalView` lacks `Process` timeout/cancellation; `WindowStore` hardcodes `NSScreen.main`.
- **Hard OS Restrictions** (do not attempt to circumvent):
  - Custom webcam recognition cannot authorize Apple Passwords, passkeys, or `LocalAuthentication` prompts.
  - Public APIs do not expose SMC battery charge-limit writes, third-party Notification Center interception, third-party window always-on-top pinning, FairPlay DRM stream capture, or general Siri chat APIs.

---

## 5. Next Development Priorities & File Guidance

- **Immediate Next Priority**:
  1. Create an Xcode app target (`MacNexus.xcodeproj` / `project.yml`) with Hardened Runtime, entitlements, stable signing, and `AppIntents` validation.
  2. Move `FaceStore` capture/Vision/CoreML onto serial worker queues + design vetted embedding model/liveness pipeline.
  3. Implement authenticated Browser Native Messaging bridge + `MediaAdapter` protocol.
- **Files Likely Requiring Modification**: `Scripts/build-app.sh` (Xcode target build integration), `Core/KeychainStore.swift`, `Core/NexusState.swift`, `Modules/Face/FaceStore.swift`, `Modules/Island/IslandController.swift`, `Modules/Media/MediaStore.swift`, `Modules/Audio/AudioView.swift`, `Modules/Shelf/ShelfStore.swift`.
- **Files to Preserve Unchanged (unless extending carefully)**: `AGENTS.md` rules/constraints, `Core/Module.swift` 15-module enum structure, `Modules/Face/FaceMath.swift` math contract, `Config/Info.plist` bundle identifier `com.macnexus.app` and privacy usage descriptions.
