# Mac Nexus — macOS API Compatibility Audit

## 1. Platform & SDK Verification

- **Package Deployment Target**: `macOS 15.0` ([Package.swift](file:///Users/shivasankar/Documents/GIT%20HUB/MacNexus/Package.swift), [Config/Info.plist](file:///Users/shivasankar/Documents/GIT%20HUB/MacNexus/Config/Info.plist)).
- **Target Architecture**: Apple Silicon (`arm64`), verified Mach-O `arm64` binary (`otool -l` confirms `platform 1`, `minos 15.0`).
- **SDK Compatibility Finding**:
  - `MacOSX27.2.sdk` defines `@State` via `#externalMacro(module: "SwiftUIMacros", type: "StateMacro")`, which **requires full Xcode** (`SwiftUIMacros` is absent from standalone Command Line Tools).
  - `MacOSX26.5.sdk` defines `SwiftUICore.State` as `@propertyWrapper` and compiles cleanly under both standalone CLT and Xcode.

---

## 2. Public Frameworks & API Availability (Verified in `MacOSX26.5.sdk`)

| Framework / API | Used By | Availability in SDK | Notes / Risks |
|---|---|---|---|
| `SwiftUI`, `AppKit` (`NSPanel`, `NSScreen`, `NSOpenPanel`, `NSSharingService`, `NSSharingServicePicker`, `NSPasteboard`, `NSWorkspace`) | Core, Island, Shelf, Clip, Files, Connect | Public, macOS 15+ | `NSScreen.auxiliaryTopLeftArea` / `auxiliaryTopRightArea` available since macOS 12; `IslandController` currently only uses `safeAreaInsets.top`. |
| `AVFoundation` (`AVCaptureSession`, `AVCapturePhotoOutput`), `Vision` (`VNDetectFaceRectanglesRequest`, `VNCoreMLRequest`), `CoreML` | Face | Public, macOS 15+ | Must move off `@MainActor` onto dedicated serial queues. |
| `ApplicationServices` (`AXUIElement*`, `AXIsProcessTrustedWithOptions`) | Space | Public, macOS 15+ | Requires user Accessibility grant; some non-standard/Electron/full-screen windows reject `kAXPositionAttribute` / `kAXSizeAttribute`. |
| `IOKit.ps` (`IOPSCopyPowerSourcesInfo/List/Description`) | Pulse, Energy | Public, macOS 15+ | Returns nil/empty on desktop Macs without battery (handled cleanly by `EnergyView` fallback). |
| `Security` (`SecItem*`) | Core / AI | Public, macOS 15+ | Add `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`. |
| `AppIntents` (`AppIntent`) | AI (`NexusInfoIntent`) | Public, macOS 13+ | Requires Xcode app target build pipeline for reliable Shortcuts/Siri discovery. |
| `CoreAudio` (`AudioHardwareCreateProcessTap`, `AudioHardwareDestroyProcessTap`) | Audio (planned) | Public (`AudioHardwareTapping.h` verified in `MacOSX26.5.sdk`, macOS 14.2+) | Requires `NSAudioCaptureUsageDescription` (already in `Info.plist`) and aggregate device + clean teardown. |
| `ScreenCaptureKit`, `LocalAuthentication`, `AuthenticationServices`, `CryptoKit`, `SwiftData` | Future modules | Present in `MacOSX26.5.sdk` | Available without third-party dependencies. |

---

## 3. Restricted / Unsupported macOS Capabilities (Do Not Misrepresent)

| Requested Capability | macOS Boundary | Technical Reason | Supported Alternative |
|---|---|---|---|
| **Authorize Apple Passwords / passkeys with custom webcam Face** | **RESTRICTED** | `LocalAuthentication` (`LAPublicDefines.h` policies 1–5) and `AuthenticationServices` only accept Secure Enclave Touch ID, paired Apple Watch, or system password; third-party RGB webcam recognition cannot satisfy system auth or inject into Passwords. | Keep Apple Passwords & native Touch ID / iPhone Face ID under OS control; restrict Nexus Face to Nexus-internal experimental/opt-in features. |
| **AppleSMC battery charge-limit control (e.g. 80% cap)** | **RESTRICTED** | Public `IOKit.ps` is read-only for battery telemetry; modifying charging thresholds requires writing private SMC keys via privileged root helper/kext. | Provide battery health readouts and advisory charge alerts using public `IOKit`. |
| **Mirror third-party macOS notifications in Island** | **RESTRICTED** | macOS offers no public API to read other apps' Notification Center banners (requires private/TCC-protected NotificationCenter DB). | Display Nexus-originated alerts and explicit module integrations only. |
| **Always-on-top pinning for third-party app windows** | **RESTRICTED** | WindowServer isolates window Z-levels per process; public `AXUIElement` cannot promote another app's window to `.floating`. | Support `.floating` `NSPanel` for Nexus's own Island/Shelf windows only. |
| **Per-browser-tab Core Audio taps & FairPlay DRM audio capture** | **RESTRICTED** | `AudioHardwareCreateProcessTap` taps by process PID (browser-wide, not individual tab), and macOS suppresses FairPlay/protected media streams from audio/screen capture. | Combine browser extension `HTMLMediaElement.volume` with per-process Core Audio taps; surface DRM limits cleanly. |
| **Siri general conversational API & native Continuity internals** | **RESTRICTED** | Siri does not expose an open LLM chat API; `AppIntents` exposes discrete user-defined actions only. AirPods battery & Handoff internals use private Apple protocols. | Use `AppIntents` + Shortcuts launcher for Siri; hand off AirDrop via `NSSharingService`; use public `IOBluetooth` for standard peripheral connection state. |
| **System-wide camera/mic usage interception** | **PARTIALLY FEASIBLE** | Nexus cannot block another app's camera/mic, though CoreAudio `kAudioDevicePropertyDeviceIsRunningSomewhere` can report active audio input device state. | Surface honest device-active status alongside Nexus's own camera state. |

---

## 4. Private API Verification

- **Result**: **Zero** private frameworks, undocumented symbols, SIP modifications, or privileged helpers are used in the current codebase.
