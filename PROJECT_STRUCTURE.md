# Mac Nexus — Project structure

Start with `AGENTS.md` for AI-agent instructions, `README.md` for setup, and `Docs/FEATURE_STATUS.md` for the implementation truth. `project-map.json` contains the same file mapping in machine-readable form.

The desktop entry point is now `NotchApp/NotBoringNotch.xcodeproj`. Its app target consumes the root package product MacNexusModules. `Sources/MacNexus/App/NexusWorkspace.swift` exports the embedded workspace, module settings and browser-host entry point. The original standalone app entry is excluded from the package.

## Original module file map

| Path | Purpose |
|---|---|
| `.gitignore` | Repository metadata or guide |
| `AGENTS.md` | Repository metadata or guide |
| `BrowserExtension/manifest.json` | Standalone Chromium extension |
| `BrowserExtension/popup.html` | Standalone Chromium extension |
| `BrowserExtension/popup.js` | Standalone Chromium extension |
| `Config/Info.plist` | Bundle configuration |
| `Docs/ARCHITECTURE.md` | Development documentation |
| `Docs/FACE_MODEL.md` | Development documentation |
| `Docs/FEATURE_STATUS.md` | Development documentation |
| `Docs/TESTING.md` | Development documentation |
| `Package.swift` | Repository metadata or guide |
| `README.md` | Repository metadata or guide |
| `Scripts/build-app.sh` | Build tooling |
| `Sources/MacNexus/App/DashboardView.swift` | Application entry point and dashboard |
| `Sources/MacNexus/App/MacNexusApp.swift` | Application entry point and dashboard |
| `Sources/MacNexus/Core/KeychainStore.swift` | Shared module metadata, state, and Keychain |
| `Sources/MacNexus/Core/Module.swift` | Shared module metadata, state, and Keychain |
| `Sources/MacNexus/Core/NexusState.swift` | Shared module metadata, state, and Keychain |
| `Sources/MacNexus/Modules/AI/AIProvider.swift` | AI transport and UI |
| `Sources/MacNexus/Modules/AI/AIView.swift` | AI transport and UI |
| `Sources/MacNexus/Modules/Audio/AudioView.swift` | Mixer development surface |
| `Sources/MacNexus/Modules/Clip/ClipboardStore.swift` | Clipboard store |
| `Sources/MacNexus/Modules/Connect/ConnectView.swift` | Apple device links |
| `Sources/MacNexus/Modules/Energy/EnergyView.swift` | Battery view |
| `Sources/MacNexus/Modules/Face/FaceMath.swift` | Face camera, embedding math and UI |
| `Sources/MacNexus/Modules/Face/FaceStore.swift` | Face camera, embedding math and UI |
| `Sources/MacNexus/Modules/Files/FilesView.swift` | Folder browser |
| `Sources/MacNexus/Modules/Flow/FlowView.swift` | Manual automation |
| `Sources/MacNexus/Modules/Island/IslandController.swift` | Floating notch panel |
| `Sources/MacNexus/Modules/Media/MediaStore.swift` | Native media adapters |
| `Sources/MacNexus/Modules/Pulse/SystemStore.swift` | System metrics |
| `Sources/MacNexus/Modules/Shelf/ShelfStore.swift` | File holding and sharing |
| `Sources/MacNexus/Modules/Shield/ShieldView.swift` | Privacy interface |
| `Sources/MacNexus/Modules/Space/WindowStore.swift` | Window tiling |
| `Sources/MacNexus/Modules/Terminal/TerminalView.swift` | Read-only diagnostics |
| `Tests/MacNexusTests/CoreTests.swift` | Unit tests |
| `PROJECT_STRUCTURE.md` | Human-readable source map |
| `project-map.json` | Machine-readable source map |

## Module wiring

All modules are declared in `Core/Module.swift`; `Core/NexusState.swift` owns shared services; `App/DashboardView.swift` maps selection to the module view. New code should be placed under its module, not in the app entry point. The extension is independent of the native app until a bridge is implemented.

## AI handoff prompt

Open this repository and read AGENTS.md, PROJECT_STRUCTURE.md, Docs/FEATURE_STATUS.md and Docs/ARCHITECTURE.md. Inspect the current implementation and complete only the next requested module. Preserve requirements, use public APIs, label limitations, and run real macOS build/tests before reporting success. Update the status and file map with every structural change.
