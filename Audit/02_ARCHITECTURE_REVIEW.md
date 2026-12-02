# Mac Nexus — Architecture Review

## 1. System Overview & Entry Point

- **Package Manifest**: [Package.swift](file:///Users/shivasankar/Documents/GIT%20HUB/MacNexus/Package.swift) (`swift-tools-version: 5.10`, `.macOS("15.0")`, zero external dependencies).
- **Entry Point**: [MacNexusApp.swift](file:///Users/shivasankar/Documents/GIT%20HUB/MacNexus/Sources/MacNexus/App/MacNexusApp.swift) defines `@main struct MacNexusApp: App` owning `@StateObject private var state = NexusState()`, presenting a `WindowGroup("Mac Nexus", id: "dashboard")` (`DashboardView`) and a `MenuBarExtra("Mac Nexus")`.
- **Module Registry**: [Module.swift](file:///Users/shivasankar/Documents/GIT%20HUB/MacNexus/Sources/MacNexus/Core/Module.swift) enumerates all 15 `NexusModule` cases, `PowerProfile` (`eco=10s`, `balanced=3s`, `performance=1s`, `unleashed=0.5s`), and shared UI components (`ModuleHeader`, `ModuleNote`).

```mermaid
flowchart TD
  App["MacNexusApp (@main)"] --> State["NexusState (@MainActor ObservableObject)"]
  App --> Dash["DashboardView (NavigationSplitView)"]
  App --> Menu["MenuBarExtra (MenuControls)"]
  Dash --> State
  Menu --> State

  State --> Island["IslandController (NSPanel)"]
  State --> Shelf["ShelfStore (UserDefaults)"]
  State --> Media["MediaStore (NSAppleScript)"]
  State --> System["SystemStore (ProcessInfo + IOKit.ps)"]
  State --> Face["FaceStore (AVFoundation + Vision + CoreML)"]
  State --> AI["AIStore -> AIClient -> KeychainStore / URLSession"]
  State --> Clip["ClipboardStore (NSPasteboard RAM)"]
  State --> Space["WindowStore (AXUIElement)"]

  Island --> Shelf
  Island --> Media
  Island --> System

  Ext["BrowserExtension/ (Chrome MV3)"] -. "DISCONNECTED (No Native Messaging)" .-> Media
```

---

## 2. State Management, Data Flow & Persistence

| Component | Lifecycle Owner | Storage / Persistence | Threading / Actor Model |
|---|---|---|---|
| `NexusState` | `MacNexusApp` (`@StateObject`) | `UserDefaults` key `"powerProfile"` | `@MainActor`; owns `Timer.publish(... on: .main)` |
| `ShelfStore` | `NexusState` | `UserDefaults` key `"nexus.shelf.references.v1"` (`[ShelfItem]` JSON URLs) | `@MainActor` |
| `ClipboardStore` | `NexusState` | In-memory `[String]` (max 30) | `@MainActor` |
| `MediaStore` | `NexusState` | Ephemeral `[MediaSession]` | `@MainActor`; `ScriptRunner.run` on `Task.detached(priority: .utility)` |
| `AIStore` / `AIClient` | `NexusState` | API keys in macOS Keychain (`service: "com.macnexus.app.ai"`); prompts/responses in RAM | `@MainActor` UI state; `URLSession.data(for:)` async; cancels via `Task` |
| `FaceStore` | `NexusState` | In-memory `[Double]?` template | `@MainActor` **(Bottleneck: synchronous `startRunning()`, `CIContext`, `VNImageRequestHandler` on MainActor)** |
| `SystemStore` | `NexusState` | Ephemeral `@Published` properties | `@MainActor`; `IOPSCopyPowerSourcesInfo` synchronous on timer tick |
| `WindowStore` | `NexusState` | Ephemeral `NSRunningApplication?` | `@MainActor`; `NSWorkspace` observer on `.main` |
| `IslandController` | `NexusState` | Ephemeral `NSPanel?` | `@MainActor` |
| `FilesView` / `TerminalView` | Local `@State` | Ephemeral view state | `TerminalView` spawns `Process` in `Task.detached(priority: .utility)` |

---

## 3. Code Quality & Architectural Findings

### Strengths
- **Minimalism & Zero Bloat**: 792 lines of Swift across 22 files; zero third-party supply-chain dependencies.
- **No Duplicate Stores**: `IslandPanelView` observes `state.shelf`, `state.media`, and `state.system` rather than creating secondary instances.
- **Honest Boundaries**: Stub/starter surfaces explicitly state what is unimplemented (`AudioView`, `ConnectView`, `FlowView`, `FaceView`, `Docs/FEATURE_STATUS.md`).

### Architectural Weaknesses & Bottlenecks
1. **MainActor Blocking in `FaceStore`** (`Sources/MacNexus/Modules/Face/FaceStore.swift:9,47,61-80`):
   - `AVCaptureSession.startRunning()` blocks the calling thread while camera hardware initializes; calling it on `@MainActor` freezes UI responsiveness.
   - `VNDetectFaceRectanglesRequest`, `CIContext().createCGImage`, and `VNCoreMLRequest` also run synchronously on `@MainActor`.
   - `CIContext()` is re-allocated on every photo capture instead of being reused once on a worker actor/queue.
2. **Global `busy` Lock in `MediaStore`** (`Sources/MacNexus/Modules/Media/MediaStore.swift:11,14,39`):
   - A single `busy` boolean serializes all players together; a stalled AppleScript reply from Spotify or Music blocks UI commands for the other player.
   - Hardcoded `apps` tuple array (`[("Spotify", ...), ("Music", ...)]`) instead of a `MediaAdapter` protocol.
3. **No Typed Event Bus or Cross-Module Orchestration** (`Core/NexusState.swift`):
   - `PowerProfile` only restarts `SystemStore`'s polling timer (`NexusState.swift:22-28`). It does not throttle or inform `MediaStore`, `FaceStore`, `FilesView`, or `AIStore`.
   - `FlowView` can only call direct imperative methods on `NexusState`; there is no `NexusEvent` stream (`mediaSessionChanged`, `powerStateChanged`, `facePresenceChanged`, `shelfChanged`).
4. **SwiftPM Executable Packaging Limits OS Integration**:
   - Without an Xcode `.xcodeproj` target, `NexusInfoIntent` (`AIView.swift:54-58`) lacks guaranteed AppIntents metadata compilation/registration, and `Scripts/build-app.sh` produces an ad-hoc unsigned bundle with no entitlements.
5. **Uncancelled `Process` in `TerminalView`** (`Sources/MacNexus/Modules/Terminal/TerminalView.swift:16-19`):
   - `readDataToEndOfFile()` and `waitUntilExit()` inside `Task.detached` have no handle stored for cancellation or timeout termination.
6. **Non-Protocol-Abstracted Views & Stores**:
   - Concrete stores are injected directly into views (`ObservedObject var store: MediaStore`), which works well for a starter but limits unit testing with mock adapters (`MediaAdapter`, `AIProviderTransport`, `WindowTilingProvider`).

---

## 4. Recommended Nexus Core Engine Architecture

To scale all 15 modules cleanly on a 16 GB Apple Silicon Mac:

1. **Core Services Layer (`Sources/MacNexus/Core/`)**:
   - `NexusEventBus`: Typed `AsyncStream<NexusEvent>` / Combine `PassthroughSubject` carrying `mediaUpdated`, `powerChanged(PowerState)`, `shelfUpdated`, `clipboardCaptured`, `facePresenceChanged` (never carrying secrets or raw frames).
   - `PowerGovernor`: Combines user `PowerProfile` + `ProcessInfo.thermalState` + `DispatchSourceMemoryPressure` + battery state into concrete worker budgets (polling cadence, concurrent task limits, optional indexer pause).
   - `NexusTheme`: Centralized color & typography tokens matching the dark native design spec (`#08090D`, `#171A23`, `#7856FF`, `#00D9FF`, `#39E58C`, `#FF496C`).
2. **Dedicated Concurrency Domains**:
   - `FaceCaptureActor` + serial `DispatchQueue("com.macnexus.face.session")` for `AVCaptureSession`, Vision, and Core ML inference.
   - `AudioTapEngine` with real-time lock-free audio render callback and `CoreAudio` aggregate device lifecycle manager.
   - `MediaCoordinator` owning conforming `MediaAdapter` implementations (AppleScript adapters, Safari extension bridge, Chromium Native Messaging host).
   - `FileIndexerActor` with bounded memory cache, cancellation, and CryptoKit streaming hashing.
3. **Xcode Project / Build Architecture**:
   - Generate or maintain an Xcode app project wrapping the SwiftPM core library so AppIntents, Safari Web Extension, entitlements, Hardened Runtime, and stable signing work cleanly alongside `swift test`.
