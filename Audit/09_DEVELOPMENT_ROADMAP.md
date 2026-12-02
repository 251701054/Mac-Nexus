# Mac Nexus — Dependency-Aware Development Roadmap

## Phase 0 — Packaging, Toolchain & Core Foundation (P0)

- **Goal**: Establish production Xcode build/signing pipeline and typed Core infrastructure.
- **Work Items**:
  1. Add Xcode app target (`MacNexus.xcodeproj` or XcodeGen `project.yml`) wrapping SwiftPM `MacNexusCore` library; configure Hardened Runtime, entitlements, stable signing, and `AppIntents` registration (`ISS-003`).
  2. Harden `KeychainStore` with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` (`ISS-006`).
  3. Add `NexusEventBus` (`AsyncStream`/`Combine`), `PowerGovernor` (thermal + memory pressure + `PowerProfile`), and `NexusTheme` tokens (`ISS-015`, `ISS-016`, `ISS-022`).
- **Frameworks**: `Foundation`, `Security`, `Combine`, `AppIntents`, `SwiftUI`.
- **Difficulty**: Low–Medium.
- **Acceptance Criteria**: Signed `.app` builds in Xcode & CI, preserves TCC grants across rebuilds, registers `NexusInfoIntent`, and passes expanded Core unit tests.

## Phase 1 — Flagship Core Engines (P1)

- **1A. Nexus Island Physical Notch & Interactions (`ISS-007`)**
  - Detect notch geometry via `NSScreen.auxiliaryTopLeftArea` / `auxiliaryTopRightArea`, add compact notch pill + hover (`NSTrackingArea`) + drag-over expansion + spring animation + multi-monitor `didChangeScreenParametersNotification` tracking.
  - *Acceptance*: Verified on notched (`Mac17,4`) and non-notched external display without overlapping menu bar items.
- **1B. Nexus Media Unified Adapters & Browser Bridge (`ISS-008`, `ISS-009`, `ISS-024`)**
  - Refactor `MediaStore` to `MediaAdapter` protocol with stable session IDs; add VLC/QuickTime adapters, artwork/duration/position, `pauseAll()`, and power-governed polling.
  - Build authenticated Chromium Native Messaging host (allowlisted extension IDs, JSON schema validation) + Safari Web Extension target.
  - *Acceptance*: 3+ simultaneous sessions (e.g. Spotify + VLC/Music + Chrome/Safari tabs) controlled from Dashboard and Island.
- **1C. Nexus Face Off-Main Queue, Model & Calibration (`ISS-004`, `ISS-005`)**
  - Move `AVCaptureSession`, Vision, and Core ML off `@MainActor` to dedicated serial queues.
  - Integrate vetted/licensed Core ML face embedding model, `VNDetectFaceLandmarksRequest` alignment, active/passive liveness checks, and calibrated threshold with documented FAR/FRR on consenting test data.
  - *Acceptance*: Zero main-thread hitching, camera LED shuts off on `stop()`/`onDisappear`, photo-spoof test rejected.
- **1D. Nexus AI Streaming, History & Council (`ISS-012`)**
  - Add `URLSession.bytes(for:)` streaming, bounded multi-turn history, token/cost estimation, and opt-in parallel Nexus Council / Router with per-provider consent and spending caps.
  - *Acceptance*: Live streaming verified with cancellation and 429/offline error handling.
- **1E. Nexus Shelf Security-Scoped Bookmarks (`ISS-011`)**
  - Persist `URL.bookmarkData(options: .withSecurityScope)`, stale-item UI badges, and Quick Look previews.

## Phase 2 — Audio Engine, Telemetry & Productivity Upgrades (P1/P2)

- **2A. Nexus Audio Core Audio Tap PoC (`ISS-010`)**: `AudioHardwareCreateProcessTap` + aggregate device + RT-safe lock-free gain/mute/limiter + guaranteed teardown cleanup, followed by per-app EQ/routing.
- **2B. Nexus Pulse & Energy Real Telemetry (`ISS-014`)**: `host_processor_info`, `vm_statistics64`, `vm.swapusage`, `DispatchSourceMemoryPressure`, `getifaddrs`, `AppleSmartBattery` cycle count/health, and Swift Charts history.
- **2C. Nexus Space Multi-Monitor & Hotkeys (`ISS-013`)**: Window-screen resolution, quarter/center layouts, `RegisterEventHotKey` shortcuts.
- **2D. Nexus Clip & Files Hardening (`ISS-017`, `ISS-018`)**: Optional `changeCount` watcher honoring `org.nspasteboard.ConcealedType`/`TransientType`, CryptoKit encrypted persistence; Files recursive enumerator, CryptoKit SHA-256 duplicates, `FileManager.trashItem` + Undo.

## Phase 3 — Shield, Flow, Terminal & UX Polish (P2/P3)

- **3A. Nexus Shield (`ISS-019`)**: CoreAudio system mic-active indicator + opt-in Face presence walk-away alerts.
- **3B. Nexus Flow & Terminal Proposals (`ISS-020`, `ISS-023`)**: Typed `FlowRule` triggers on `NexusEventBus`, Terminal `Process` timeout/cancellation + explicit command-preview approval workflow.
- **3C. UI/UX & Accessibility (`ISS-022`)**: Full palette tokens, VoiceOver labels, Reduced Motion support, and guided permission onboarding.
