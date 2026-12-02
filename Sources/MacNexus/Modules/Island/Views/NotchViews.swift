import SwiftUI

struct ExpandedNotchView: View {
    @EnvironmentObject var state: NexusState
    @EnvironmentObject var machine: NotchStateMachine
    @EnvironmentObject var router: NotchModuleRouter
    @EnvironmentObject var prefs: NotchPreferences

    private var isWorkspace: Bool { machine.state == .fullWorkspace }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            headerBar
            categoryStrip
            moduleStrip

            ScrollView {
                NotchModuleContentView()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
            }
            .defaultScrollAnchor(.top)
            .id(router.destination)
            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 15))
        }
        .padding(.top, state.island.metrics?.hasPhysicalNotch == true
            ? (state.island.metrics?.notchRect.height ?? 28) + 4 : 12)
        .padding(.horizontal, 16)
        .padding(.bottom, 14)
        .contextMenu {
            Button(prefs.hoverExpansionEnabled ? "Disable Hover Expansion" : "Enable Hover Expansion") {
                prefs.hoverExpansionEnabled.toggle()
            }
            if !prefs.favoriteModules.isEmpty {
                Menu("Favorites") {
                    ForEach(prefs.favoriteModules) { module in
                        Button(module.rawValue) { router.select(.module(module)) }
                    }
                }
            }
            Button("Collapse") { machine.forceCollapse() }
        }
    }

    private var headerBar: some View {
        HStack(spacing: 10) {
            Image(systemName: router.destination.icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(NexusTheme.cyan)
                .frame(width: 28, height: 28)
                .background(NexusTheme.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                .accessibilityHidden(true)
            Text(router.destination.title)
                .font(.headline)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)

            Spacer(minLength: 4)

            Button {
                router.select(.module(.media))
            } label: {
                Image(systemName: "music.note")
            }
            .help("Media")
            .accessibilityLabel("Media")

            Button {
                router.select(.module(.shelf))
            } label: {
                Image(systemName: "tray")
            }
            .help("Shelf")
            .accessibilityLabel("Shelf")

            Button { prefs.pinExpanded.toggle() } label: {
                Image(systemName: prefs.pinExpanded ? "pin.fill" : "pin")
                    .foregroundStyle(prefs.pinExpanded ? NexusTheme.cyan : Color.secondary)
            }
            .help(prefs.pinExpanded ? "Unpin Notch" : "Pin Notch")
            .accessibilityLabel(prefs.pinExpanded ? "Unpin Notch" : "Pin Notch")

            Button {
                if isWorkspace {
                    machine.transition(to: .expanded)
                } else {
                    machine.expandFullWorkspace()
                }
            } label: {
                Image(systemName: isWorkspace ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
            }
            .help(isWorkspace ? "Shrink Workspace" : "Enlarge Workspace")
            .accessibilityLabel(isWorkspace ? "Shrink Workspace" : "Enlarge Workspace")

            if isWorkspace {
                Menu {
                    Picker("Power", selection: $state.profile) {
                        ForEach(PowerProfile.allCases) { Text($0.rawValue).tag($0) }
                    }
                } label: {
                    Image(systemName: "bolt.circle")
                }
                .menuIndicator(.hidden)
                .accessibilityLabel("Power profile")
                .help("Power profile")
            }

            SettingsLink { Image(systemName: "gearshape") }
                .help("Settings")
                .accessibilityLabel("Settings")

            Button { machine.forceCollapse() } label: {
                Image(systemName: "xmark")
            }
            .help("Collapse (Esc)")
            .accessibilityLabel("Collapse Notch")
        }
        .buttonStyle(.borderless)
        .font(.system(size: 12, weight: .medium))
    }

    private var categoryStrip: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                ForEach(NexusCategory.allCases) { category in
                    let selected = router.selectedCategory == category
                    Button {
                        router.selectCategory(category, preferences: prefs)
                    } label: {
                        Label(category.rawValue, systemImage: category.icon)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(selected ? NexusTheme.violet.opacity(0.35) : .white.opacity(0.06), in: Capsule())
                            .foregroundStyle(selected ? .white : .secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
        .scrollIndicators(.hidden)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var moduleStrip: some View {
        let destinations = router.destinations(for: router.selectedCategory, preferences: prefs)
        let favorites = prefs.favoriteModules.map(NotchModuleDestination.module)
        let items = favorites.filter { destinations.contains($0) }
            + destinations.filter { !favorites.contains($0) }
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(items) { dest in
                    let selected = router.destination == dest
                    Button {
                        router.select(dest)
                    } label: {
                        Label(dest.title, systemImage: dest.icon)
                            .font(.caption.weight(selected ? .semibold : .regular))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(selected ? NexusTheme.cyan.opacity(0.22) : .white.opacity(0.05), in: RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(selected ? NexusTheme.cyan.opacity(0.6) : .clear, lineWidth: 1)
                            )
                            .foregroundStyle(selected ? .white : .secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

}

struct DragDropNotchView: View {
    @EnvironmentObject var state: NexusState
    @EnvironmentObject var machine: NotchStateMachine
    @State private var isTargeted = false

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "tray.and.arrow.down.fill")
                    .font(.title2)
                    .foregroundStyle(isTargeted ? NexusTheme.mint : NexusTheme.violet)
                Text("Drop into Nexus Shelf")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Button("Done") { machine.endDragAndDrop() }
                    .buttonStyle(.bordered)
            }

            VStack(spacing: 6) {
                Text("Release files, folders, images, or URLs here")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.9))
                Text("Target shelf: \(state.shelf.activeBucket.rawValue) · \(state.shelf.items.count) total references")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [6]))
                    .foregroundStyle(isTargeted ? NexusTheme.mint : NexusTheme.violet)
                    .background(NexusTheme.violet.opacity(isTargeted ? 0.18 : 0.08), in: RoundedRectangle(cornerRadius: 16))
            )
            .dropDestination(for: URL.self) { urls, _ in
                state.shelf.add(urls)
                state.notchRouter.select(.module(.shelf))
                machine.endDragAndDrop()
                return !urls.isEmpty
            } isTargeted: { targeted in
                isTargeted = targeted
            }
        }
        .padding(.top, max(12, (state.island.metrics?.notchRect.height ?? 28)))
        .padding(.horizontal, 18)
        .padding(.bottom, 16)
    }
}

struct AuthNotchView: View {
    @EnvironmentObject var state: NexusState
    @EnvironmentObject var machine: NotchStateMachine

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(state.face.cameraRunning ? NexusTheme.mint : NexusTheme.violet, lineWidth: 2.5)
                    .frame(width: 52, height: 52)
                Image(systemName: state.face.cameraRunning ? "faceid" : "video.slash")
                    .font(.title2)
                    .foregroundStyle(state.face.cameraRunning ? NexusTheme.mint : .white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Nexus Face")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                Text(state.face.status)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                HStack(spacing: 8) {
                    Button(state.face.cameraRunning ? "Stop Camera" : "Start Camera") {
                        if state.face.cameraRunning { state.face.stop() } else { state.face.start() }
                    }
                    .font(.caption)
                    if state.face.cameraRunning {
                        Button("Verify") { state.face.capture(enroll: false) }.font(.caption)
                    }
                    Button("Close") { machine.forceCollapse() }.font(.caption)
                }
            }
            Spacer()
        }
        .padding(.top, max(12, (state.island.metrics?.notchRect.height ?? 28)))
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }
}

struct ShareNotchView: View {
    @ObservedObject var shelf: ShelfStore
    @ObservedObject var ai: AIStore
    @State private var selected = Set<UUID>()
    var onOpenAI: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ModuleHeader(title: "Nexus Share", subtitle: "Native AirDrop, Messages, Mail, ZIP archive, and AI file summary.")
            let items = shelf.items(in: shelf.activeBucket)
            HStack {
                Button("Select all") { selected = Set(items.map(\.id)) }
                Button("Compress ZIP") { shelf.compressToZip(selected) }.disabled(selected.isEmpty)
                Button("Analyze with AI") {
                    if let prompt = shelf.buildAISummaryPrompt(for: selected) {
                        ai.attachedTextSummary = prompt
                        onOpenAI?()
                    }
                }
                .disabled(selected.isEmpty)
            }
            .font(.caption)

            if items.isEmpty {
                Text("No items in \(shelf.activeBucket.rawValue). Drag files to the notch or add via Shelf.")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(items) { item in
                            Toggle(item.name, isOn: Binding(
                                get: { selected.contains(item.id) },
                                set: { if $0 { selected.insert(item.id) } else { selected.remove(item.id) } }
                            ))
                            .toggleStyle(.checkbox)
                            .font(.caption)
                        }
                    }
                }
                .frame(maxHeight: 110)
            }

            HStack(spacing: 8) {
                Button("AirDrop") { shelf.airDrop(selected) }.disabled(selected.isEmpty)
                Button("Messages") { shelf.shareViaMessages(selected) }.disabled(selected.isEmpty)
                Button("Mail") { shelf.shareViaMail(selected) }.disabled(selected.isEmpty)
                SharePicker(urls: shelf.validURLs(selected)) { open in
                    shelf.isSharingPickerOpen = open
                }
                .frame(width: 82, height: 24)
            }
            if !shelf.status.isEmpty {
                Text(shelf.status).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

struct NotchModuleContentView: View {
    @EnvironmentObject var state: NexusState
    @EnvironmentObject var router: NotchModuleRouter

    var body: some View {
        switch router.destination {
        case .share:
            ShareNotchView(shelf: state.shelf, ai: state.ai) {
                router.select(.module(.ai))
                state.island.focusForTextInput()
            }
        case .module(let mod):
            switch mod {
            case .island: IslandSettingsView(prefs: state.preferences, machine: state.notchMachine)
            case .media: MediaView(store: state.media, compact: true)
            case .face: FaceView(store: state.face)
            case .ai:
                AIView(store: state.ai)
            case .pulse: PulseView(store: state.system, compact: false)
            case .shield: ShieldView(face: state.face)
            case .energy: EnergyView(store: state.system)
            case .files:
                FilesView(store: state.files, shelf: state.shelf)
            case .audio: AudioView(media: state.media)
            case .clip: ClipboardView(store: state.clipboard)
            case .space: WindowView(store: state.windows)
            case .connect: ConnectView()
            case .flow: FlowView()
            case .terminal:
                TerminalView(store: state.terminal)
            case .shelf: ShelfView(store: state.shelf, compact: true)
            }
        }
    }
}
