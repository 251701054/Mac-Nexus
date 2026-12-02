# Mac Nexus — Feature Verification Checklist

Checkboxes are checked (`[x]`) **only** for features classified as `VERIFIED WORKING` with test evidence.

## 01 - Nexus Island

- [ ] **Native notch detection** (`PARTIALLY IMPLEMENTED`, P1) — Only reads screen.safeAreaInsets.top (33.5 pt on Mac17,4) to offset panel below menu bar; ignores auxiliaryTopLeftArea/RightArea
- [ ] **Automatic notch positioning** (`PARTIALLY IMPLEMENTED`, P1) — Creates fixed 460x340 panel below menu bar when toggled; no top-edge notch anchoring
- [ ] **Compatibility with Macs without a physical notch** (`IMPLEMENTED BUT UNTESTED`, P2) — Uses max(24, screen.safeAreaInsets.top) fallback offset
- [ ] **Hover-to-expand interaction** (`MISSING`, P1) — No NSTrackingArea or hover handler implemented
- [ ] **Click-to-expand interaction** (`PARTIALLY IMPLEMENTED`, P1) — Only toggled via Dashboard button or MenuBarExtra button
- [ ] **Smooth spring animations** (`MISSING`, P2) — Immediate frame set and orderFrontRegardless / orderOut without animation
- [ ] **Compact and expanded states** (`PARTIALLY IMPLEMENTED`, P1) — Only single 460x340 expanded NSPanel exists; no compact pill state
- [ ] **Automatic collapse** (`MISSING`, P2) — Only closes on manual toggle/X button
- [ ] **Media playback display in Island** (`IMPLEMENTED BUT UNTESTED`, P1) — Renders MediaView(store: state.media, compact: true) in Media tab
- [ ] **Album artwork in Island** (`MISSING`, P2) — No artwork fetched or rendered
- [ ] **Audio waveform visualization** (`MISSING`, P3) — No audio level tap or waveform view
- [ ] **Multiple media session indicators** (`IMPLEMENTED BUT UNTESTED`, P1) — Media tab lists ForEach(store.sessions) when manually refreshed
- [ ] **Battery percentage in Island** (`MISSING`, P2) — Island System tab renders PulseView(compact: true), which omits battery (battery is only in EnergyView)
- [ ] **Charging animations** (`MISSING`, P3) — No power-source change notification or animation
- [ ] **AirPods connection animations** (`MISSING`, P3) — No IOBluetooth / CoreBluetooth / AirPods listener
- [ ] **Bluetooth connection notifications** (`MISSING`, P3) — Not implemented
- [ ] **System monitoring widgets in Island** (`IMPLEMENTED BUT UNTESTED`, P2) — Island System tab renders PulseView(compact: true) showing cores, RAM, thermal, uptime
- [ ] **Calendar events in Island** (`MISSING`, P3) — No EventKit integration
- [ ] **Timers and stopwatch in Island** (`MISSING`, P3) — Not implemented
- [ ] **Download progress in Island** (`MISSING`, P3) — Not implemented
- [ ] **Notification previews in Island** (`RESTRICTED`, P3) — Restricted/unimplemented; macOS provides no public API to intercept third-party notifications
- [ ] **Screen recording indicators in Island** (`MISSING`, P3) — Not implemented
- [ ] **Facial recognition animations in Island** (`MISSING`, P2) — No Face integration in IslandPanelView
- [ ] **Local and cloud AI quick access in Island** (`MISSING`, P2) — No AI tab or quick prompt in IslandPanelView
- [ ] **Clipboard integration in Island** (`MISSING`, P2) — No Clip tab in IslandPanelView
- [ ] **Drag-and-drop file shelf in Island** (`IMPLEMENTED BUT UNTESTED`, P1) — ShelfView(store: state.shelf, compact: true) in default Shelf tab
- [ ] **Global keyboard shortcuts** (`MISSING`, P2) — No NSEvent.addGlobalMonitorForEvents or Carbon hotkey registration
- [ ] **Custom notch dimensions** (`MISSING`, P3) — Hardcoded width=460, height=340
- [ ] **Custom themes** (`MISSING`, P3) — Hardcoded .black background and .purple accent
- [ ] **Full-screen application compatibility** (`IMPLEMENTED BUT UNTESTED`, P2) — Uses collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
- [ ] **Multiple monitor compatibility** (`PARTIALLY IMPLEMENTED`, P1) — Always picks NSScreen.main at toggle time; never updates on screen parameter changes
- [ ] **Mission Control compatibility** (`IMPLEMENTED BUT UNTESTED`, P2) — Uses .nonactivatingPanel and .floating level
- [ ] **Desktop Spaces compatibility** (`IMPLEMENTED BUT UNTESTED`, P2) — Uses .canJoinAllSpaces
- [ ] **Menu bar collision prevention** (`IMPLEMENTED BUT UNTESTED`, P1) — Places panel below max(24, screen.safeAreaInsets.top); compact notch pill absent
- [ ] **Display resolution changes** (`MISSING`, P2) — No NSApplication.didChangeScreenParametersNotification observer
- [ ] **Window layering and focus behaviour** (`IMPLEMENTED BUT UNTESTED`, P1) — Uses NSPanel(.nonactivatingPanel) with .floating level; orderFrontRegardless()

## 02 - Nexus Media

- [ ] **Spotify native integration** (`IMPLEMENTED BUT UNTESTED`, P1) — Fixed AppleScript adapter queries Spotify when com.spotify.client is running
- [ ] **Apple Music native integration** (`IMPLEMENTED BUT UNTESTED`, P1) — Fixed AppleScript adapter queries Music when com.apple.Music is running
- [ ] **VLC native integration** (`MISSING`, P2) — Not in MediaStore.apps; VLC.app is installed on test Mac
- [ ] **IINA native integration** (`MISSING`, P2) — Not implemented; IINA.app is installed on test Mac
- [ ] **Apple Podcasts native integration** (`MISSING`, P3) — Not implemented
- [ ] **QuickTime Player native integration** (`MISSING`, P3) — Not implemented
- [ ] **Apple TV app native integration** (`MISSING`, P3) — Not implemented
- [ ] **Other native media apps** (`MISSING`, P2) — Hardcoded static tuple array; no adapter protocol
- [ ] **YouTube / YouTube Music browser control** (`PARTIALLY IMPLEMENTED`, P1) — Standalone Chrome MV3 popup.js controls HTML5 video/audio on granted sites; does NOT communicate with native Mac Nexus
- [ ] **Netflix / Prime Video / Disney+ browser control** (`PARTIALLY IMPLEMENTED`, P2) — HTML5 <video> play/pause/volume works in extension popup when site permitted, no native bridge; DRM stream capture restricted
- [ ] **SoundCloud / Instagram / HTML5 sites control** (`PARTIALLY IMPLEMENTED`, P1) — Extension queries video,audio elements with active/started playback on granted origins; standalone only
- [ ] **Safari browser media integration** (`MISSING`, P1) — No Safari Web Extension target or AppleScript Safari tab bridge
- [ ] **Google Chrome / Edge / Brave integration** (`PARTIALLY IMPLEMENTED`, P1) — Standalone MV3 extension in BrowserExtension/ only; no Native Messaging host
- [ ] **Firefox browser integration** (`MISSING`, P3) — No Firefox WebExtension manifest/adapter
- [ ] **Automatic detection of active media sessions** (`PARTIALLY IMPLEMENTED`, P1) — Native MediaStore requires manual Refresh button; no background polling or event listener
- [ ] **Detection of multiple simultaneous playing apps** (`IMPLEMENTED BUT UNTESTED`, P1) — Loops over running Spotify + Music and populates sessions array
- [ ] **Detection of individual browser tabs** (`PARTIALLY IMPLEMENTED`, P1) — Extension enumerates tabs and frames, but isolated inside popup.js
- [ ] **Identification of source application** (`IMPLEMENTED BUT UNTESTED`, P2) — MediaSession.app stores Spotify or Music
- [ ] **Identification of website and tab** (`PARTIALLY IMPLEMENTED`, P1) — Extension reads tab.title in popup; never sent to native app
- [ ] **Song title** (`IMPLEMENTED BUT UNTESTED`, P2) — Native AppleScript fetches name of current track
- [ ] **Artist name** (`IMPLEMENTED BUT UNTESTED`, P2) — Native AppleScript fetches artist of current track
- [ ] **Album artwork** (`MISSING`, P2) — Not implemented
- [ ] **Playback duration** (`MISSING`, P2) — Not implemented
- [ ] **Playback position** (`PARTIALLY IMPLEMENTED`, P2) — Extension reads el.currentTime; native omits position
- [ ] **Play and pause** (`IMPLEMENTED BUT UNTESTED`, P1) — Native runs playpause AppleScript; extension toggles el.play()/pause()
- [ ] **Previous and next track** (`IMPLEMENTED BUT UNTESTED`, P1) — Native runs previous track / next track AppleScript
- [ ] **Seeking** (`MISSING`, P2) — Not implemented
- [ ] **Shuffle and repeat controls** (`MISSING`, P3) — Not implemented
- [ ] **Playback speed** (`MISSING`, P3) — Not implemented
- [ ] **Individual source volume** (`PARTIALLY IMPLEMENTED`, P1) — Extension adjusts HTMLMediaElement.volume; native MediaStore has no volume slider
- [ ] **Individual source muting** (`MISSING`, P1) — Not implemented
- [ ] **Pause all media** (`PARTIALLY IMPLEMENTED`, P1) — Extension has Pause all listed; native MediaStore has no pauseAll
- [ ] **Resume all supported media** (`MISSING`, P2) — Not implemented
- [ ] **Audio output selection in Media** (`MISSING`, P2) — Not implemented
- [ ] **Live lyrics** (`RESTRICTED`, P3) — Not implemented; system/streaming apps restrict lyrics extraction
- [ ] **Media prioritization** (`MISSING`, P3) — Not implemented
- [ ] **Auto-pause during calls / resume after meetings** (`MISSING`, P2) — Not implemented
- [ ] **Handling terminated apps and closed tabs** (`IMPLEMENTED BUT UNTESTED`, P2) — Native filters NSRunningApplication; extension catches scripting errors and rescans
- [ ] **Protected / DRM-based content handling** (`RESTRICTED`, P2) — AppleScript does not touch protected buffers; extension handles DOM play/pause only

## 03 - Nexus Face

- [ ] **Camera permission handling** (`IMPLEMENTED BUT UNTESTED`, P1) — Requests access explicitly on Start camera; reports denied or cancelled status
- [ ] **Face enrollment** (`PARTIALLY IMPLEMENTED`, P1) — Captures single photo when user-supplied Core ML model is loaded; stores single [Double] in RAM only
- [ ] **Multiple-angle facial enrollment** (`MISSING`, P2) — Single-shot capture only
- [ ] **Face detection** (`IMPLEMENTED BUT UNTESTED`, P1) — Uses VNDetectFaceRectanglesRequest on captured photo CIImage
- [ ] **Facial landmarks** (`MISSING`, P1) — Not implemented; crops raw bounding box directly
- [ ] **Facial embeddings** (`EXTERNAL DEPENDENCY`, P1) — No model bundled; requires user to pick external .mlmodel/.mlpackage/.mlmodelc (image -> 1..4096 multiArray)
- [x] **Facial identity comparison (math)** (`VERIFIED WORKING`, P2) — FaceMath.cosine validates length, finiteness, non-zero norm, clamps [-1, 1]
- [ ] **End-to-end facial identity comparison** (`EXTERNAL DEPENDENCY`, P1) — Implemented in FaceStore.process(data:error:), but blocked on external Core ML model + hardware test
- [ ] **Similarity threshold calibration** (`MISSING`, P1) — Displays raw cosine score only; explicitly avoids pass/fail decision
- [ ] **Recognition speed & off-main execution** (`PARTIALLY IMPLEMENTED`, P1) — Runs session.startRunning(), VNImageRequestHandler, CIContext() synchronously on @MainActor!
- [ ] **Multiple authorized profiles** (`MISSING`, P2) — Single optional template: [Double]?
- [ ] **Low-light / appearance / glasses / pose robustness** (`MISSING`, P2) — No calibration, quality gating, or pose checks
- [ ] **Multiple-face detection** (`IMPLEMENTED BUT UNTESTED`, P2) — Rejects capture unless found.count == 1
- [ ] **Liveness detection / anti-spoofing** (`MISSING`, P1) — None implemented; documented explicitly as missing
- [ ] **Encrypted biometric storage** (`MISSING`, P2) — Templates kept in RAM only (nil on restart); no Keychain/CryptoKit persistence
- [ ] **Enrollment deletion** (`IMPLEMENTED BUT UNTESTED`, P2) — clearEnrollment() resets template, enrolled flag, and score
- [ ] **Recovery mechanism** (`MISSING`, P2) — No recovery flow (since no lock/auth gate uses FaceStore)
- [ ] **Camera shutdown when unnecessary** (`IMPLEMENTED BUT UNTESTED`, P1) — FaceView.onDisappear calls store.stop(); stopRequested flag handles race
- [ ] **On-device processing & no biometric uploads** (`IMPLEMENTED BUT UNTESTED`, P1) — Zero network calls in FaceStore.swift; frames/vectors never saved
- [ ] **Notch recognition animations** (`MISSING`, P3) — No integration between FaceStore and IslandController
- [ ] **Apple Passwords / passkey authorization via webcam Face** (`RESTRICTED`, P0) — Impossible via public macOS APIs; LocalAuthentication/AuthenticationServices require system-managed Touch ID, Apple Watch, or password; custom webcam cannot satisfy Secure Enclave/Apple Passwords
- [ ] **Cross-device iPhone Face ID AutoFill control** (`RESTRICTED`, P3) — Managed exclusively by macOS/iOS Continuity & AuthenticationServices

## 04 - Nexus AI

- [ ] **OpenAI / ChatGPT API integration** (`EXTERNAL DEPENDENCY`, P1) — Implemented (/v1/responses, store:false); request & response parsing unit-tested; no live API call made
- [ ] **Claude / Anthropic API integration** (`EXTERNAL DEPENDENCY`, P1) — Implemented (/v1/messages, x-api-key, anthropic-version 2023-06-01); missing-key guard tested
- [ ] **Gemini / Google API integration** (`EXTERNAL DEPENDENCY`, P1) — Implemented (x-goog-api-key header, model path-traversal validation); path check unit-tested
- [ ] **Grok / Perplexity / DeepSeek / Mistral / OpenRouter APIs** (`EXTERNAL DEPENDENCY`, P1) — Implemented endpoint table + bearer auth + choices[0].message.content parser
- [ ] **Ollama local model integration** (`EXTERNAL DEPENDENCY`, P1) — Implemented (http://127.0.0.1:11434/api/chat); response parsing unit-tested; local server optional
- [ ] **Siri / Apple Intelligence integration** (`PARTIALLY IMPLEMENTED`, P2) — Opens com.apple.shortcuts and defines NexusInfoIntent; Siri exposes no general chat API; SwiftPM packaging lacks guaranteed AppIntents registration
- [ ] **Microsoft Copilot official integration** (`MISSING`, P3) — Not implemented
- [ ] **MLX local inference integration** (`MISSING`, P2) — Not implemented
- [ ] **API key Keychain storage** (`IMPLEMENTED BUT UNTESTED`, P1) — KeychainStore uses SecItemAdd/Update/CopyMatching/Delete with kSecClassGenericPassword
- [ ] **Dynamic model discovery** (`MISSING`, P2) — Manual free-text TextField only
- [ ] **Streaming responses** (`MISSING`, P1) — Uses non-streaming URLSession.data(for:)
- [ ] **Markdown rendering & code highlighting** (`MISSING`, P2) — Plain SwiftUI Text(store.response)
- [ ] **Conversation history & search** (`MISSING`, P1) — Single-turn prompt/response strings in memory only; cleared on provider switch
- [ ] **File, image, document & screen attachments** (`MISSING`, P2) — Text prompt only; no attachments
- [ ] **Voice input & output** (`MISSING`, P3) — Not implemented
- [ ] **Request cancellation & error handling** (`IMPLEMENTED BUT UNTESTED`, P1) — task?.cancel() + AIError enum + HTTP status check + NoRedirectDelegate
- [ ] **Token usage, cost estimation & spending limits** (`MISSING`, P2) — Not implemented
- [ ] **Nexus Council / Router / Fusion** (`MISSING`, P2) — Not implemented
- [ ] **Nexus Agent (controlled tool actions)** (`MISSING`, P2) — Not implemented
- [ ] **Consumer subscription cookie/session reuse** (`RESTRICTED`, P0) — Explicitly prohibited; requires official API keys or external website links

## 05 - Nexus Pulse

- [ ] **Active CPU cores, Physical RAM capacity, Thermal state, Uptime** (`IMPLEMENTED BUT UNTESTED`, P2) — Reads activeProcessorCount, physicalMemory, thermalState, systemUptime on timer
- [ ] **CPU utilization (real-time)** (`MISSING`, P1) — Not implemented (only core count)
- [ ] **GPU utilization** (`MISSING`, P2) — Not implemented
- [ ] **Memory utilization, pressure & swap** (`MISSING`, P1) — Only displays total physicalMemory capacity (16.0 GiB)
- [ ] **Storage usage & Disk activity** (`MISSING`, P2) — Not implemented
- [ ] **Network upload/download speed** (`MISSING`, P2) — Not implemented
- [ ] **Hardware temperatures** (`MISSING`, P3) — Not implemented; only thermalState enum
- [ ] **Process listing, per-process CPU/RAM & energy** (`MISSING`, P2) — Not implemented
- [ ] **Performance history, charts & custom alerts** (`MISSING`, P2) — Single instantaneous snapshot only
- [ ] **Monitoring frequency configuration** (`IMPLEMENTED BUT UNTESTED`, P2) — NexusState.restartMonitoring() changes Timer interval (10s / 3s / 1s / 0.5s)

## 06 - Nexus Shield

- [ ] **Nexus camera status, stop & clear reference** (`IMPLEMENTED BUT UNTESTED`, P2) — Reads FaceStore.cameraRunning and wires Stop / Clear buttons
- [ ] **Owner presence & walk-away detection** (`MISSING`, P2) — Not implemented
- [ ] **Automatic screen lock via supported mechanism** (`MISSING`, P2) — Not implemented
- [ ] **Shoulder-surfing & additional face detection** (`MISSING`, P2) — Not implemented in Shield (FaceStore only rejects !=1 face on manual capture)
- [ ] **Sensitive-window / private file protection & overlays** (`MISSING`, P2) — Not implemented
- [ ] **System-wide camera & mic usage indicators** (`MISSING`, P2) — Only reports Nexus's own FaceStore.cameraRunning
- [ ] **Clipboard privacy & sensitive-info detection** (`MISSING`, P1) — Not implemented

## 07 - Nexus Energy

- [ ] **Battery percentage, charging status & power source** (`IMPLEMENTED BUT UNTESTED`, P2) — SystemStore uses IOPSCopyPowerSourcesInfo/List/Description; EnergyView renders UI
- [ ] **Battery health, cycle count & max capacity** (`MISSING`, P2) — Not implemented
- [ ] **Charging history, discharge rate & remaining time** (`MISSING`, P2) — Not implemented
- [ ] **Application energy estimates & degradation analysis** (`MISSING`, P3) — Not implemented
- [ ] **Power profiles (Eco/Balanced/Performance/Unleashed)** (`PARTIALLY IMPLEMENTED`, P1) — Only adjusts SystemStore polling timer interval (10s / 3s / 1s / 0.5s)
- [ ] **Power-source automation & battery alerts** (`MISSING`, P2) — Not implemented
- [ ] **Charging limit hardware control (e.g. 80% cap)** (`RESTRICTED`, P3) — Restricted; public macOS APIs do not support modifying SMC charging thresholds without private SMC keys/privileged helper

## 08 - Nexus Files

- [ ] **Folder selection & immediate directory browsing** (`IMPLEMENTED BUT UNTESTED`, P2) — Implemented in FilesView using contentsOfDirectory + NSWorkspace.open + shelf.add
- [ ] **Dual-pane management & file operations (copy/move/delete/Trash/undo/batch rename)** (`MISSING`, P2) — Not implemented
- [ ] **Recursive indexing, metadata & natural-language search** (`MISSING`, P2) — Immediate folder substring match only
- [ ] **Duplicate detection with cryptographic hashes** (`MISSING`, P2) — Not implemented
- [ ] **Quick Look previews, categorization, large files & app leftovers** (`MISSING`, P2) — Not implemented
- [ ] **AI-assisted file organization & secure file storage** (`MISSING`, P3) — Not implemented
- [ ] **Hidden files, permissions, external drives & iCloud Drive** (`MISSING`, P2) — Skips hidden files unconditionally; no iCloud/volume handling

## 09 - Nexus Audio

- [ ] **Per-application audio mixer UI surface** (`UI ONLY`, P1) — Renders honest placeholder UI ('Audio engine not connected'), note, Media refresh button, and Apple docs link
- [ ] **Core Audio process taps (AudioHardwareCreateProcessTap)** (`MISSING`, P1) — Not implemented; AudioHardwareCreateProcessTap confirmed present in macOS 26.5 SDK CoreAudio.tbd
- [ ] **Per-app volume, muting, balance, EQ & normalization** (`MISSING`, P1) — Not implemented
- [ ] **Master volume, audio ducking & meeting detection** (`MISSING`, P2) — Not implemented
- [ ] **Per-app output device routing & multi-device switching** (`MISSING`, P2) — Not implemented; simultaneous independent multi-device clock sync requires per-app aggregate devices
- [ ] **Audio spectrum visualization & profiles (Music/Cinema/Gaming)** (`MISSING`, P3) — Not implemented
- [ ] **Browser-tab-level audio mixer & DRM audio** (`RESTRICTED`, P2) — HTML5 tab volume works in standalone BrowserExtension only; Core Audio taps capture per-process (browser-wide) and macOS excludes FairPlay DRM audio

## 10 - Nexus Clip

- [ ] **Manual text clipboard capture, copy & clear (30-item RAM history)** (`IMPLEMENTED BUT UNTESTED`, P2) — Implemented in ClipboardStore + ClipboardView
- [ ] **Optional background capture with sensitive-content exclusion** (`MISSING`, P1) — Not implemented; capture is strictly manual
- [ ] **Image, file & rich-text clipboard history + previews + search + pins** (`MISSING`, P2) — String-only entries; no search, pins, or previews
- [ ] **Encrypted clipboard persistence, expiration & auto-cleanup** (`MISSING`, P2) — Memory-only array
- [ ] **OCR & AI clipboard actions (rewrite/summarize/translate)** (`MISSING`, P3) — Not implemented
- [ ] **Global shortcut, Notch & Shelf integration** (`MISSING`, P2) — Not implemented

## 11 - Nexus Space

- [ ] **Accessibility permission request & check** (`IMPLEMENTED BUT UNTESTED`, P1) — Uses AXIsProcessTrustedWithOptions and AXIsProcessTrusted
- [ ] **Left and right half-screen tiling of last active app** (`IMPLEMENTED BUT UNTESTED`, P1) — Tracks NSWorkspace didActivateApplicationNotification; converts Cocoa bottom-left to AX top-left coordinates
- [ ] **Quarter-screen, center, custom resize & drag-to-snap** (`MISSING`, P2) — Left/right halves only
- [ ] **Global keyboard shortcuts & workspace profile restoration** (`MISSING`, P2) — No hotkeys or layout persistence
- [ ] **Multiple monitor support & display coordinate translation** (`PARTIALLY IMPLEMENTED`, P1) — Hardcodes NSScreen.main and assumes primary screen alignment
- [ ] **Always-on-top for arbitrary third-party windows** (`RESTRICTED`, P3) — Restricted on macOS without private SkyLight/CGS window-level hooks or code injection

## 12 - Nexus Connect

- [ ] **Apple Continuity guide & Finder AirDrop shortcut** (`UI ONLY`, P3) — Buttons open support URL and AirDrop.app
- [ ] **Apple device status, AirPods battery, Continuity/Handoff integration** (`PARTIALLY IMPLEMENTED`, P2) — Not implemented; Apple keeps Continuity/AirPods battery internals mostly private/system-managed

## 13 - Nexus Flow

- [ ] **Manual cross-module action buttons** (`IMPLEMENTED BUT UNTESTED`, P2) — Three manual buttons mutating NexusState
- [ ] **Trigger engine (time/app/battery/device/file/media/idle/presence)** (`MISSING`, P2) — Not implemented
- [ ] **Visual workflow editor, conditionals, persistence & logs** (`MISSING`, P2) — Not implemented
- [ ] **AI-generated workflows & guarded shell/Shortcuts actions** (`MISSING`, P2) — Not implemented

## 14 - Nexus Terminal

- [ ] **Fixed read-only diagnostic commands** (`IMPLEMENTED BUT UNTESTED`, P2) — Spawns Process directly without shell interpolation on detached utility task
- [ ] **Natural-language command generation, explanation & risk detection** (`MISSING`, P2) — Not implemented
- [ ] **Interactive approved command execution, streaming output, CWD & logs** (`MISSING`, P2) — Not implemented; single read-only buffer only

## 15 - Nexus Shelf & Share

- [ ] **Drag-and-drop file/URL holding & NSOpenPanel picker** (`IMPLEMENTED BUT UNTESTED`, P1) — ShelfView .dropDestination(for: URL.self) + NSOpenPanel chooseFiles()
- [ ] **Automatic persistence across app restarts** (`IMPLEMENTED BUT UNTESTED`, P1) — Encodes [ShelfItem] to JSON in UserDefaults (nexus.shelf.references.v1)
- [ ] **Security-scoped bookmarks** (`MISSING`, P1) — Stores plain URLs only; breaks under App Sandbox after restart
- [ ] **Dragging files out, opening & reference-only removal** (`IMPLEMENTED BUT UNTESTED`, P1) — .draggable(item.url), NSWorkspace.open, and items.removeAll
- [ ] **Native AirDrop & NSSharingServicePicker** (`IMPLEMENTED BUT UNTESTED`, P1) — Uses NSSharingService(named: .sendViaAirDrop) and NSSharingServicePicker
- [ ] **Missing/moved file indicator & undo** (`PARTIALLY IMPLEMENTED`, P2) — validURLs() filters missing files on share, but UI shows no broken indicator and no undo
- [ ] **Multiple shelves (named/pinned/temp/private/screenshot/download)** (`MISSING`, P2) — Single flat items array only
- [ ] **Quick Look, text snippets, search & duplicate warning** (`MISSING`, P2) — URLs only; no Quick Look, search, or snippet cards
- [ ] **File tools (ZIP, image/PDF/video conversion, encryption)** (`MISSING`, P2) — Not implemented
- [ ] **Direct cloud drives (Google Drive/OneDrive), QR & local network transfer** (`MISSING`, P3) — Only via whatever extensions user installed in NSSharingServicePicker

