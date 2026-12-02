import SwiftUI
import AVFoundation
import UniformTypeIdentifiers

@MainActor
public struct NexusWorkspace: View {
    fileprivate static var services: NexusState { EmbeddedServices.shared }
    private let systemGraphs: AnyView
    @ObservedObject private var state = services
    @ObservedObject private var router = services.notchRouter
    private let openShelf: () -> Void
    private let showSettings: () -> Void

    public init<Graphs: View>(showSettings: @escaping () -> Void, openShelf: @escaping () -> Void, @ViewBuilder systemGraphs: () -> Graphs) {
        self.openShelf = openShelf
        self.systemGraphs = AnyView(systemGraphs())
        self.showSettings = showSettings
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                ForEach(NexusCategory.allCases) { category in
                    Button {
                        if let first = destinations(category).first { router.select(first) }
                    } label: {
                        Image(systemName: category.icon)
                            .scaleEffect(1.05)
                            .frame(width: 32, height: 25)
                            .background(router.selectedCategory == category ? Color.white.opacity(0.15) : .clear, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .help(category.rawValue.capitalized)
                    .accessibilityLabel(category.rawValue.capitalized)
                }
                Spacer()
                Picker("Power", selection: $state.profile) {
                    ForEach(PowerProfile.allCases) { Text($0.rawValue).tag($0) }
                }
                .fixedSize()
            }
            HStack(spacing: 6) {
                ForEach(destinations(router.selectedCategory)) { item in
                    Button { router.select(item) } label: {
                        HStack {
                            Image(systemName: item.icon)
                            if router.destination == item { Text(item.title) }
                        }
                        .padding(5)
                        .background(router.destination == item ? Color.white.opacity(0.12) : .clear, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .help(item.title)
                    .accessibilityLabel(item.title)
                }
                Spacer()
            }
            ScrollView {
                if router.destination == .module(.island) {
                    Button("Open Notch Settings", action: showSettings)
                } else if router.destination == .module(.flow) {
                    FlowView(openShelf: openShelf)
                } else if router.destination == .module(.pulse) {
                    systemGraphs.frame(height: 150)
                } else {
                    NotchModuleContentView()
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .id(router.destination)
        }
        .padding(.horizontal)
        .environmentObject(state)
        .environmentObject(router)
        .onAppear {
            if !destinations(router.selectedCategory).contains(router.destination), let first = destinations(router.selectedCategory).first { router.select(first) }
        }
        .onDisappear { state.face.stop() }
    }

    private func destinations(_ category: NexusCategory) -> [NotchModuleDestination] {
        router.destinations(for: category, preferences: state.preferences).filter {
            $0 != .module(.media) && $0 != .module(.shelf) && $0 != .module(.clip)
        }
    }

    public static func runBrowserHost() -> Never {
        BrowserBridgeHost.runStdioBridgeAndExit()
    }
}


@MainActor
public struct NexusModuleSettings: View {
    @ObservedObject private var state = NexusWorkspace.services
    @State private var selection: SettingsSection = .ai

    public init() {}

    public var body: some View {
        VStack(alignment: .leading) {
            Picker("Module settings", selection: $selection) {
                ForEach([SettingsSection.ai, .face, .mediaBridge, .permissions, .power]) { section in
                    Text(section.rawValue).tag(section)
                }
            }
            ScrollView {
                DashboardView(prefs: state.preferences, media: state.media, embeddedSection: selection)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding()
        .environmentObject(state)
    }
}

@MainActor private enum EmbeddedServices {
    static let shared = NexusState()
    static let player = LocalMusicPlayer()
}

@MainActor private final class LocalMusicPlayer: NSObject, ObservableObject, AVAudioPlayerDelegate {
    private var player: AVAudioPlayer?
    @Published var title = ""
    @Published var playing = false
    @Published var error = ""

    func load(_ url: URL) {
        let granted = url.startAccessingSecurityScopedResource()
        defer { if granted { url.stopAccessingSecurityScopedResource() } }
        do {
            let next = try AVAudioPlayer(contentsOf: url)
            next.delegate = self
            guard next.prepareToPlay(), next.play() else { error = "Playback could not start."; return }
            player?.stop()
            player = next
            title = url.deletingPathExtension().lastPathComponent
            playing = true
            error = ""
        } catch { self.error = error.localizedDescription }
    }

    func toggle() {
        guard let player else { return }
        if player.isPlaying { player.pause() } else { player.play() }
        playing = player.isPlaying
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in self.playing = self.player?.isPlaying ?? false }
    }
}

@MainActor public struct NexusHomeMedia: View {
    @ObservedObject private var media = EmbeddedServices.shared.media
    @ObservedObject private var player = EmbeddedServices.player
    @State private var choosing = false
    public init() {}
    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button("Open Music File…") { choosing = true }
                if !player.title.isEmpty {
                    Button(player.playing ? "Pause" : "Play") { player.toggle() }
                    Text(player.title).lineLimit(1)
                }
            }
            if !player.error.isEmpty { Text(player.error).font(.caption) }
            Divider()
            ScrollView { MediaView(store: media, compact: true) }.frame(maxHeight: 220)
        }
        .onAppear { media.refresh() }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.audio]) { result in
            if case .success(let url) = result { player.load(url) }
        }
    }
}
