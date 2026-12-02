# Mac Nexus — instructions for coding agents

Read this file first. Then read PROJECT_STRUCTURE.md, Docs/FEATURE_STATUS.md, Docs/ARCHITECTURE.md and Docs/TESTING.md. Treat the current source as the source of truth, not the original product concept. This repository is a starter, not a shipping app.

## User requirements (preserve)
- Native macOS app named Mac Nexus, Apple Silicon first, 16 GB target. Dark native design. All 15 modules remain separately maintainable.
- Dynamic Notch with shared media controls, multiple simultaneous native and webpage media sessions, file shelf and native sharing (AirDrop and available system services).
- Facial recognition only as Nexus's biometric feature. No fingerprint enrollment or UI. Apple Passwords and its passkey provider must remain Apple's; custom facial recognition cannot authorize system prompts. Never bypass those restrictions, store the login password, inject credentials, or claim system Face ID.
- AI hub supports ChatGPT/OpenAI, Gemini, Claude, Siri and other major providers, plus optional local models. Use official APIs or links and Apple-supported App Intents/Shortcuts. Do not require local models or conflate consumer subscription with API credits. No account/session-cookie scraping.
- Apple ecosystem only. No Android integration. Performance modes may allow resource-heavy tasks but must honor memory pressure, thermal state, privacy and user consent; no intentional resource waste.

## Code conventions
- Swift 5 mode via SwiftPM, macOS 15 minimum, SwiftUI main views, AppKit for OS interaction. New service files belong in the relevant module folder. Reusable state and interfaces belong in Core. Add new dependencies only with justification.
- `NexusState` owns long-lived services. UI observes each service directly. Avoid duplicate stores (especially shelf, media and camera) and avoid circular references. Keep UI updates on MainActor; move expensive capture, ML, scripting, indexing and audio processing to appropriate worker queues. Use cancellation and explicit lifecycle management.
- Preserve stable bundle identifier and file formats unless a migration is included. No private frameworks, undocumented system hooks, SIP changes, privileged daemons or shell injection.
- Explicit opt-in for camera, microphone/audio capture, accessibility, file access, automation and cloud requests. No always-on capture or upload by default. Never log/store API keys, prompts, raw face frames or credential material. Keychain for API secrets. Keep biometric model input and template local. A similarity score is not an authentication decision.
- Treat filenames, browser text, external model responses and file contents as untrusted data. No implicit execution. Never add arbitrary AI shell execution; preview exact commands and obtain confirmation before any future write/delete/external action.
- For file sharing, invoke native system share services; recipient selection stays with macOS. Removing a shelf item must never delete the original. File references are not durable security-scoped bookmarks; implement bookmarks and migration if sandboxing is introduced.
- Do not fabricate metrics, controls, provider responses, or integration success. If a feature is stubbed, label it plainly in UI and status docs. Test permissions denied, missing apps, offline services and stale files.

## Workflow for another AI
1. Inspect the target files and identify the smallest independently testable change.
2. Confirm public framework availability for target macOS; use current official provider docs for APIs.
3. Implement the service + UI, with error states, permissions and cancellation.
4. Add tests or a reproducible manual acceptance test. Run `swift test`, `./Scripts/build-app.sh`, and relevant smoke tests on a Mac. Do not report build success without macOS SDK compilation.
5. Update Docs/FEATURE_STATUS.md and PROJECT_STRUCTURE.md (and tests). Keep implementation separate from backlog. Summarize changed files and known limitations.

## Prioritized next tasks
1. Compile on real macOS and fix SDK/actor/permission issues. Make proper Xcode app target and stable signing for distribution and App Intents discovery.
2. Build a secure browser native messaging bridge (paired allowlisted extension IDs, explicit opt-in, versioned messages, no arbitrary execution) and Safari extension; merge into MediaStore with stable session IDs. Implement background monitoring with cancellation.
3. Improve dynamic notch geometry for external displays, hover/drop expansion and animation without interfering with menu bar.
4. Move camera/ML to dedicated queues; design licensed face embedding model, calibration, anti-spoofing and safe product boundary. No credential authorization.
5. Implement audio process-tap proof of concept with safe restoration and failure cleanup. Add per-app volume then EQ/routing after testing.
6. Extend CPU/GPU monitoring, battery history, clipboard, privacy and automation. Add AI Council only with per-provider consent and budget controls.
