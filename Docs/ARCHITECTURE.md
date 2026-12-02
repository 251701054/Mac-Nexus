# Architecture

```mermaid
flowchart TD
  A[MacNexusApp] --> S[NexusState]
  A --> D[Dashboard / MenuBarExtra]
  S --> I[IslandController / NSPanel]
  I --> SH[ShelfStore]
  I --> ME[MediaStore]
  I --> SYS[SystemStore]
  D --> S
  S --> SH & ME & SYS & FACE[FaceStore] & AI[AIStore] & CLIP[ClipboardStore] & W[WindowStore]
  SH --> SHARE[NSSharingService]
  ME --> MUSIC[Fixed AppleScript]
  FACE --> V[AVFoundation / Vision / optional Core ML]
  AI --> K[Keychain]
  AI --> REST[Explicit HTTPS or local Ollama]
  W --> AX[Accessibility]
  B[Standalone browser extension] -. future native messaging .-> ME
```

State: services are single shared instances. Shelf persists URL references in UserDefaults; power profile persists there as well. Clipboard and face reference are memory only. AI credentials use Keychain; prompts/responses currently memory only. No database, external backend, or privileged helper. Services report their real errors and states.

Future event bus: define typed events (`mediaSessionChanged`, `shelfChanged`, `powerStateChanged`) without embedding secrets; route through the central state. Make native media adapters conform to a common protocol with stable session IDs and capability flags. Browser native messaging must authenticate extension IDs, enforce message size/schema, and allowlist playback actions. Do not expose a public HTTP server or accept arbitrary script execution.

Audio roadmap: follow Apple's Core Audio taps sample. Capture a process/group, configure aggregate device and IO callbacks, safely mute original output while rendering processed stream, add gain/limiter, then routing/EQ. Restore original audio on failure or termination. Test sample rates, device changes, sleep/wake, latency and protected media. Never claim a tap alone controls the original stream.

Power roadmap: adapt work to thermal/memory pressure and battery; current profile only changes SystemStore polling. Camera currently synchronous for the starter, must move to a dedicated serial session queue; model inference also needs off-main execution before production. Face reference is never used as a credential gate. App Intents requires validation in real Xcode target.

Official references:
- https://developer.apple.com/documentation/appkit/nssharingservice
- https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps
- https://developer.apple.com/documentation/vision
- https://developer.apple.com/documentation/appintents
- https://developer.apple.com/documentation/localauthentication
- https://developers.openai.com/api/reference/resources/responses/methods/create
