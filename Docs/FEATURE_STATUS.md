# Feature status — v0.1.0

<<<<<<< HEAD
The current desktop target uses the upstream Not Boring Notch UI. Its Nexus tab hosts the existing modules, and the native Settings window includes Mac Nexus settings. The verification below applies to the earlier standalone build. Check NotchApp/MAC_NEXUS.md for integration limits.
=======
The current desktop target uses the upstream Not Boring Notch UI. Intelligence navigation, AI provider settings, Terminal and Quick Actions have been removed from the desktop UI. Clipboard capture is off until enabled in the Clipboard tab. Its Nexus tab hosts the existing modules, and the native Settings window includes Mac Nexus settings. The verification below applies to the earlier standalone build. Check NotchApp/MAC_NEXUS.md for integration limits.
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)

The earlier status reflects source implementation plus initial Apple Silicon macOS compilation, unit test run (`CoreTests`, 3/3 passing), and Release `.app` bundle launch verification (`MacNexus` with `MacOSX26.5.sdk`). Interactive hardware, permission, AppleScript, Accessibility, and live AI API paths remain untested. The browser extension is syntax checked, not browser tested.

| Module | Current implementation | Next / missing |
|---|---|---|
| Island | Top-anchored NSPanel with hover, keyboard toggle, live compact status, drop expansion, and a tabbed workspace that resizes for the selected module | Interactive verification across displays, full-screen modes, sharing and accessibility |
<<<<<<< HEAD
| Media | Spotify and Music discovery/metadata/commands through fixed AppleScript; standalone Chromium tab controller | Native extension bridge, Safari, stable session IDs, universal playback adapters, live updates, artwork, lyrics |
| Face | Explicit camera start/stop, Vision detection, optional Core ML face embedding comparison with in-memory reference | Trusted model, model-specific preprocessing, worker queue, calibration, anti-spoofing; no system auth ever |
| AI | REST adapters for OpenAI, Claude, Gemini, Grok, Perplexity, DeepSeek, Mistral, OpenRouter, Ollama; Keychain; provider web links; Siri App Intent example | Live API tests, streaming/history, model discovery, council/router/budget, signed App Intents registration |
=======
| Media | The original Home player displays the active session with an optional waveform timeline that follows playback levels and bass. Its Media popover lists simultaneous Apple Music, Spotify, VLC, QuickTime and connected Chrome playback. Native controls use opt-in Automation. Home supports shuffle in Spotify and Apple Music, Favorites in Apple Music, and Spotify’s Liked Songs shortcut with Accessibility permission. Chrome controls target the selected HTML media element. | Live verification across players, Safari support and broader app coverage |
| Face | Explicit camera start/stop, Vision detection, optional Core ML face embedding comparison with in-memory reference | Trusted model, model-specific preprocessing, worker queue, calibration, anti-spoofing; no system auth ever |
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
| Pulse | Active cores, physical RAM capacity, thermal state, uptime | Actual CPU/GPU usage, memory pressure, history, network, process list |
| Shield | Nexus camera status, stop, clear face reference | Presence/shoulder-surfing policy and secure opt-in lock workflow |
| Energy | Battery level, charging, power source | Battery health/cycles, history, energy estimates; no charging control |
| Files | Choose folder, filter immediate names, open, add to shelf | Recursive indexing, dual pane, duplicates, smart actions |
| Audio | Module UI and native media discovery | Actual per-process gain, tap engine, output suppression/routing, EQ, tab volume integration |
<<<<<<< HEAD
| Clip | Explicit text capture, copy, clear, in-memory 30-item history | Optional safe auto capture, image/file history, encrypted persistence |
| Space | AX permission and left/right tiling of previously active app | Multi-monitor geometry, saved layouts, shortcuts |
| Connect | Apple Continuity information and Finder AirDrop shortcut; Shelf native AirDrop | Device state, AirPods battery and supported device integrations; no Android |
| Flow | Explicit module actions | Event system, scheduling, editor, approvals, safe actions |
| Terminal | Fixed read-only diagnostics | AI explanation and reviewed command proposals |
| Shelf | Multi-item URL storage, persistence, file drop/open/drag, native share picker/AirDrop | Bookmarks, multiple shelves, Quick Look, compression/conversion, private shelf, progress |

Power profiles: actual implementation is monitoring interval only. No GPU/CPU caps, continuous camera, AI preloading, or power benchmarks. APIs can change; endpoints and all permissions require testing. No shipping claims.
=======
| Clip | Opt-in text and image capture, copy, clear, in-memory 30-item history | File history and persistent history are absent |
| Space | AX permission and left/right tiling of previously active app | Live multi-display validation, saved layouts, shortcuts |
| Connect | Apple Continuity information and Finder AirDrop shortcut; Shelf native AirDrop | Device state, AirPods battery and supported device integrations; no Android |
| Shelf | Multi-item URL storage, persistence, file drop/open/drag, native share picker/AirDrop | Bookmarks, multiple shelves, Quick Look, compression/conversion, private shelf, progress |

Power profiles: actual implementation is monitoring interval only. No GPU/CPU caps, continuous camera, AI preloading, or power benchmarks. APIs can change; endpoints and all permissions require testing. No shipping claims.

Expanded island width follows the hosting display. Navigation and status controls occupy equal areas on opposite sides of the camera, with horizontal scrolling when space is limited.
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
