import SwiftUI
import AVFoundation
import ApplicationServices

enum SettingsSection: String, CaseIterable, Identifiable {
    case appearance = "Notch Appearance"
    case modules = "Modules & Favorites"
    case mediaBridge = "Media & Browser Bridge"
<<<<<<< HEAD
    case ai = "AI Providers"
=======
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
    case face = "Face & Biometrics"
    case permissions = "Permissions & Privacy"
    case power = "Power Profiles"
    case shortcuts = "Shortcuts & Startup"
    case about = "About Mac Nexus"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .appearance: "rectangle.topthird.inset.filled"
        case .modules: "square.grid.2x2"
        case .mediaBridge: "play.rectangle"
<<<<<<< HEAD
        case .ai: "sparkles"
=======
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
        case .face: "faceid"
        case .permissions: "hand.raised"
        case .power: "bolt.fill"
        case .shortcuts: "keyboard"
        case .about: "info.circle"
        }
    }
}

struct DashboardView: View {
    @EnvironmentObject var state: NexusState
    @ObservedObject var prefs: NotchPreferences
    @ObservedObject var media: MediaStore
    @State private var section: SettingsSection = .appearance

    var embeddedSection: SettingsSection? = nil

    var body: some View {
        if embeddedSection != nil {
            VStack(alignment: .leading, spacing: 12) { settingsBody }
        } else {
            settingsNavigation
        }
    }

    private var settingsNavigation: some View {
        NavigationSplitView {
            List(SettingsSection.allCases, selection: $section) { item in
                Label(item.rawValue, systemImage: item.icon).tag(item)
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 225)
        } detail: {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Text("MAC NEXUS  /  SETTINGS")
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Open Notch") { state.island.toggle(state: state) }
                            .buttonStyle(.borderedProminent)
                            .tint(NexusTheme.violet)
                    }
                    Divider()
                    settingsBody
                }
                .padding(24)
            }
            .background(NexusTheme.obsidian)
        }
        .tint(NexusTheme.violet)
    }

    @ViewBuilder private var settingsBody: some View {
        switch embeddedSection ?? section {
        case .appearance:
            IslandSettingsView(prefs: prefs, machine: state.notchMachine)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Hover delay: \(String(format: "%.2fs", prefs.hoverDelay))")
                    Slider(value: $prefs.hoverDelay, in: 0.05...0.8, step: 0.05)
                }
                HStack {
                    Text("Collapse delay: \(String(format: "%.2fs", prefs.collapseDelay))")
                    Slider(value: $prefs.collapseDelay, in: 0.15...2.0, step: 0.05)
                }
                HStack {
                    Text("Animation speed: \(String(format: "%.1fx", prefs.animationSpeed))")
                    Slider(value: $prefs.animationSpeed, in: 0.5...2.0, step: 0.1)
                }
                HStack {
                    Text("Expanded width: \(Int(prefs.expandedWidth)) pt")
                    Slider(value: $prefs.expandedWidth, in: 460...720, step: 20)
                }
                HStack {
                    Text("Expanded height: \(Int(prefs.expandedHeight)) pt")
                    Slider(value: $prefs.expandedHeight, in: 300...520, step: 20)
                }
            }

        case .modules:
            ModuleHeader(title: "Modules & Favorites", subtitle: "All 15 modules hosted inside Nexus Island.")
            ForEach(NexusModule.allCases.filter { $0 != .island }) { mod in
                HStack {
                    Label(mod.rawValue, systemImage: mod.icon)
                    Spacer()
                    Text(mod.category.rawValue).font(.caption).foregroundStyle(.secondary)
                    Button(prefs.favoriteModules.contains(mod) ? "Pinned" : "Favorite") {
                        prefs.toggleFavorite(mod)
                    }
                    .buttonStyle(.bordered)
                    Button("Open in Notch") {
                        state.island.openModule(.module(mod))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(NexusTheme.violet)
                }
            }

        case .mediaBridge:
            ModuleHeader(title: "Browser Native Messaging Bridge", subtitle: "Pair Chromium extension ID with Mac Nexus MultiPlayer.")
<<<<<<< HEAD
=======
            Toggle("Enable browser bridge", isOn: Binding(get: { media.bridgeEnabled }, set: media.setBridgeEnabled))
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            TextField("Chromium Extension ID (32 lowercase letters)", text: $media.bridgeExtensionID)
            HStack {
                Button("Install Chrome Native Host") { media.installChromeNativeHostManifest() }
                Button("Refresh Media Now") { media.refresh() }
            }
            Text(media.status).font(.caption).foregroundStyle(.secondary)
<<<<<<< HEAD
            MediaView(store: media, compact: false)

        case .ai:
            AIView(store: state.ai)

=======
            if !media.bridgeStatus.isEmpty { ModuleNote(text: media.bridgeStatus) }
            MediaView(store: media, compact: false)

>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
        case .face:
            FaceView(store: state.face)

        case .permissions:
            ModuleHeader(title: "Permissions & Privacy", subtitle: "Explicit, on-demand OS permissions.")
            Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 10) {
                GridRow {
                    Text("Camera (Nexus Face)")
                    Text(AVCaptureDevice.authorizationStatus(for: .video) == .authorized ? "Authorized" : "Not granted / Prompt on use")
                        .foregroundStyle(.secondary)
                }
                GridRow {
                    Text("Accessibility (Nexus Space)")
                    Text(AXIsProcessTrusted() ? "Authorized" : "Not granted")
                        .foregroundStyle(.secondary)
                }
                GridRow {
                    Text("Apple Passwords / Passkeys")
                    Text("Managed strictly by macOS")
                        .foregroundStyle(NexusTheme.mint)
                }
            }
            Button("Request Accessibility") { state.windows.requestAccess() }
            ShieldView(face: state.face)

        case .power:
            ModuleHeader(title: "Power & Storage", subtitle: "Apple Silicon thermal, memory pressure, and polling controls.")
            Picker("Power profile", selection: $state.profile) {
                ForEach(PowerProfile.allCases) { Text($0.rawValue).tag($0) }
            }
            Text(state.profile.summary).font(.caption).foregroundStyle(.secondary)
            Text("Thermal state: \(state.system.thermal) · Memory pressure: \(state.power.memoryPressure.rawValue)")
                .font(.caption)
            HStack {
                Button("Clear Shelf References") { state.shelf.clear() }
                Button("Clear Clipboard History") { state.clipboard.clear() }
            }

        case .shortcuts:
            ModuleHeader(title: "Shortcuts & Startup", subtitle: "Background utility lifecycle and login configuration.")
            Toggle("Show Dock icon (switch from background utility mode)", isOn: $prefs.showDockIcon)
            Toggle("Show Menu Bar icon", isOn: $prefs.showMenuBarIcon)
            Toggle("Launch at login", isOn: $prefs.launchAtLogin)
            if !state.startupStatus.isEmpty {
                Text(state.startupStatus).font(.caption).foregroundStyle(.secondary)
            }
            ModuleNote(text: "Global toggle shortcut: Cmd+Shift+N. Collapse open notch: Esc. Trackpad horizontal swipe inside open notch switches modules.")

        case .about:
            ModuleHeader(title: "Mac Nexus v0.1.0", subtitle: "Everything your Mac should have been.")
            Text("Native SwiftUI & AppKit notch-first utility for Apple Silicon.")
            ModuleNote(text: "Preferences window does not auto-open at launch; Mac Nexus initializes directly in the top display notch.")
        }
    }
}

