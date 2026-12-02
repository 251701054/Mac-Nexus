# Mac Nexus — Competitor & Feature Gap Analysis

## 1. Benchmark Landscape

| Domain | Established Tools / Native macOS | Mac Nexus Current State | Key Gap | Differentiation Opportunity |
|---|---|---|---|---|
| **Dynamic Notch** | Boring Notch, NotchNook, Alcove, MediaMate | Detached `460×340` `NSPanel` below menu bar; manual toggle; Shelf/Media/System tabs | Lacks physical notch geometry, compact pill, hover/drag expansion, spring animations, artwork, battery/Bluetooth HUD | Unified hub connecting Notch directly to **File Shelf + MultiPlayer + System + AI + Clipboard** in one zero-dependency native Swift app |
| **Media & Audio** | SoundSource, Background Music, macOS Now Playing | Fixed AppleScript (Spotify/Music only) + disconnected Chrome MV3 popup; `AudioView` is UI-only | No `AudioHardwareCreateProcessTap` engine, no browser native bridge, no Safari extension, no EQ/routing | Combining **browser tab-level HTML5 control + native Core Audio process taps** solves the browser-tab limitation that pure Core Audio mixers have |
| **Facial Biometrics** | Apple Touch ID / Continuity iPhone Face ID | Vision face detection + optional external Core ML cosine math (`FaceStore`, `FaceMath`) | No bundled model, no landmarks, no liveness, no calibration; cannot touch Apple Passwords | Transparent local presence/privacy shield (walk-away/shoulder-surfing warning) that explicitly respects Apple Passwords |
| **AI Hub** | ChatGPT.app, Claude.app, Raycast AI | Single-turn REST client for 9 providers + Ollama + Keychain + `NexusInfoIntent` | No streaming, no multi-turn history, no attachments, no Council/Router/Fusion | **Multi-provider BYOK Council + Router + local Ollama/MLX** with strict per-provider consent, `"store": false`, and cost budgets |
| **Clipboard & Shelf** | Maccy, Paste, Dropover | `ClipboardStore` (manual 30-item text RAM); `ShelfStore` (drop/pick/drag-out + native AirDrop/Share) | Clip lacks background watch/search/images/encryption; Shelf lacks security-scoped bookmarks, ZIP/PDF tools, multiple shelves | Tight **Island ↔ Shelf ↔ Clip ↔ AI** handoff without leaving current workspace |
| **Window & Files** | Rectangle, Magnet, AltTab, DaisyDisk, Finder | `WindowStore` (left/right half-tile of last active app); `FilesView` (single-folder name filter) | Space lacks quarters/hotkeys/multi-monitor; Files lacks duplicate hashing, Trash/Undo, Quick Look | Privacy-first duplicate/leftover cleanup + AI organization proposals with explicit approval |
| **System & Energy** | iStat Menus, Stats, AlDente, macOS Activity Monitor | `SystemStore` (cores, total RAM, thermalState, uptime, basic battery %) | Lacks CPU%, memory pressure, swap, disk/network I/O, history charts; SMC charge caps are OS-restricted | Power-profile governor that actually adapts Nexus's own ML/polling/indexing workloads to Apple Silicon thermal & battery state |
| **Automation & Terminal** | Apple Shortcuts, BetterTouchTool, Raycast, Warp | `FlowView` (3 manual buttons); `TerminalView` (3 fixed read-only binaries) | No trigger/event engine, no AI proposal/approval pipeline | Safety-first **Proposal → Preview → Explicit Approval** automation connecting Nexus modules without arbitrary shell execution |

---

## 2. Strategic Positioning Conclusion

Mac Nexus's biggest opportunity is **cross-module integration** inside a single lightweight (`~38 MB` idle footprint) native Swift/AppKit app rather than running 8 separate menu-bar utilities. Right now, however, every category trails dedicated competitors significantly on depth and runtime verification. Closing the gap requires finishing the core engines (`Island`, `Media+Bridge`, `Face+Queue`, `AudioTap`, `AI Streaming`) before adding secondary polish.
