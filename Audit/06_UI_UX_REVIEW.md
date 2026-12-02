# Mac Nexus — UI/UX & Visual Design Review

## 1. Visual System & Palette Audit

| Design Target | Expected Specification | Actual Implementation ([DashboardView.swift](file:///Users/shivasankar/Documents/GIT%20HUB/MacNexus/Sources/MacNexus/App/DashboardView.swift), [IslandController.swift](file:///Users/shivasankar/Documents/GIT%20HUB/MacNexus/Sources/MacNexus/Modules/Island/IslandController.swift)) | Status |
|---|---|---|---|
| Dark Native Appearance | Modern macOS dark surface | `.preferredColorScheme(.dark)` on `WindowGroup` and `IslandPanelView`; `Color(nsColor: .windowBackgroundColor)` | Partial |
| Brand Palette (`#08090D`, `#171A23`, `#7856FF`, `#00D9FF`, `#39E58C`, `#FF496C`) | Unified Obsidian/Graphite/Violet/Cyan/Mint/Red tokens | Uses generic system `.windowBackgroundColor`, `.black`, `.quaternary`, and `.purple` tint; no centralized theme file | Missing |
| Typography (`SF Pro`, `SF Mono`, `SF Symbols`) | Consistent hierarchy | Uses `.largeTitle.bold()`, `.caption.monospaced()`, `.system(.body, design: .monospaced)` in `TerminalView`, `SF Symbols` in `Module.swift` | Implemented |
| Liquid Glass Materials | Optional translucent materials where supported | Uses `.quaternary` and opaque `.black` (`IslandController.swift:34`); no `.ultraThinMaterial` / `.glassEffect` | Missing |

---

## 2. Surface-by-Surface Inspection

- **Dashboard (`DashboardView.swift`)**: Clean `NavigationSplitView` (`min: 195, ideal: 220` sidebar) with all 15 modules, top `PowerProfile` picker (`Eco`, `Balanced`, `Performance`, `Unleashed`), and scrollable detail pane (`850×560` min, `900×612` observed at launch).
  - *Gap*: No permission status summary banner, no keyboard shortcut hints, and switching away from `FaceView` stops the camera (`onDisappear`), while switching away from `FilesView` or `TerminalView` loses local `@State` folder/output because state is view-local rather than store-backed.
- **Dynamic Notch (`IslandController.swift`)**: Currently renders a detached `460×340` black rounded (`24 pt`) `NSPanel` below the menu bar on manual toggle.
  - *Gap*: Does not sit inside the hardware notch (`auxiliaryTopLeftArea`/`auxiliaryTopRightArea` gap of `185×33.5 pt` on `Mac17,4`), has no compact status pill, no spring animations, and no hover/drag expansion.
- **Honest Empty, Loading, and Error States**:
  - `AIView`, `MediaView`, `FaceView`, `TerminalView`, `ShelfView`, `WindowView`, `ClipboardView`, and `FilesView` disable primary action buttons while `busy == true` and render `status` captions and `ModuleNote` disclaimers.
  - `AudioView` clearly states `"Audio engine not connected"` rather than rendering fake sliders.
  - *Gap*: `ShelfView` lacks a visual badge for stale/missing file URLs (`validURLs()` silently filters them out during AirDrop/Share), and `AIView` uses `Text(store.response)` rather than scrollable Markdown rendering (long responses can expand awkwardly inside the outer `ScrollView`).

---

## 3. Accessibility, Keyboard & Motion Audit

| Check | Observation | Recommendation |
|---|---|---|
| VoiceOver / Accessibility Labels | Icon-only buttons in `MediaView.swift:69` (`backward.fill`, `playpause.fill`, `forward.fill`, `pause.fill`) and `IslandController.swift:26` (`xmark.circle`) lack `.accessibilityLabel(...)`. `ShelfView.swift:63-64` uses `.help("Open")` / `.help("Remove reference only")`. | Add explicit `.accessibilityLabel` to every icon-only button and status badge. |
| Keyboard Navigation & Shortcuts | No global shortcuts (`Island`, `Clip`, `Shelf`, `Space`), no `Cmd+Return` send shortcut in `AIView`. | Add `keyboardShortcut` modifiers in views and `RegisterEventHotKey` for global actions. |
| Reduced Motion | No animations currently exist in `IslandController` or module views. | Respect `@Environment(\.accessibilityReduceMotion)` when introducing spring transitions in Island. |
| Text Contrast | `.secondary` on `.black.opacity(0.4)` / `.quaternary` works in dark mode, though `Color.black` in `IslandPanelView` should use subtle border contrast (`white.opacity(0.12)`) against dark wallpapers. | Add hairline border and semantic contrast tokens. |

---

## 4. Runtime Visual Verification Note

- Launched `dist/Mac Nexus.app` on `macOS 27.2.1` (`Mac17,4`) and verified via `CGWindowListCopyWindowInfo` that the `900×612` Dashboard window and MenuBarExtra item rendered at startup without crashes. Interactive screenshots of all 15 tabs and Island states remain **NOT ASSESSED** in this CLI-based audit.
