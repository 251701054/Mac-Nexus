import SwiftUI
import AVFoundation
import UniformTypeIdentifiers

@MainActor
public struct NexusWorkspace: View {
    fileprivate static var services: NexusState { EmbeddedServices.shared }
    private let systemGraphs: AnyView
    @ObservedObject private var state = services
    @ObservedObject private var router = services.notchRouter
    private let showSettings: () -> Void
    private let addToShelf: (URL) -> Bool
    private let openShelf: () -> Void
    private let reportHeight: (CGFloat) -> Void
    @State private var moduleHeight: CGFloat = 205
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init<Graphs: View>(showSettings: @escaping () -> Void, addToShelf: @escaping (URL) -> Bool, openShelf: @escaping () -> Void, reportHeight: @escaping (CGFloat) -> Void, @ViewBuilder systemGraphs: () -> Graphs) {
        self.systemGraphs = AnyView(systemGraphs())
        self.showSettings = showSettings
        self.addToShelf = addToShelf
        self.openShelf = openShelf
        self.reportHeight = reportHeight
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                ViewThatFits(in: .horizontal) {
                    categoryBar(showsLabels: true)
                    categoryBar(showsLabels: false)
                }
                Spacer(minLength: 4)
                Picker("Power profile", selection: $state.profile) {
                    ForEach(PowerProfile.allCases) { Text($0.rawValue).tag($0) }
                }
                .labelsHidden()
                .fixedSize()
                .accessibilityLabel("Power profile")
                .help("Power profile")
            }

            ScrollView(.horizontal) {
                HStack(spacing: 5) {
                    ForEach(destinations(router.selectedCategory)) { item in
                        navigationButton(item.title, icon: item.icon, selected: router.destination == item) {
                            select(item)
                        }
                    }
                }
                .padding(2)
            }
            .scrollIndicators(.hidden)
            .accessibilityLabel("Modules")

            ScrollView {
                moduleContent
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .padding(14)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height.rounded(.up) } action: { height in
                        moduleHeight = min(max(height, 110), 286)
                    }
                    .id(router.destination)
                    .transition(.opacity)
            }
            .frame(height: moduleHeight)
            .defaultScrollAnchor(.top)
            .background(Color(red: 0.065, green: 0.072, blue: 0.092), in: RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16).strokeBorder(.white.opacity(0.09))
                    .allowsHitTesting(false)
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 6)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) { $0.size.height.rounded(.up) } action: { height in
            reportHeight(height)
        }
        .environmentObject(state)
        .environmentObject(router)
        .onAppear {
            if !destinations(router.selectedCategory).contains(router.destination),
               let first = destinations(router.selectedCategory).first {
                router.select(first)
            }
        }
        .onDisappear { state.face.stop() }
    }

    @ViewBuilder
    private var moduleContent: some View {
        switch router.destination {
        case .module(.island):
            Button("Open Notch Settings", action: showSettings)
                .buttonStyle(.borderedProminent)
        case .module(.pulse):
            systemGraphs.frame(height: 234)
        case .module(.files):
            FilesView(store: state.files, shelf: state.shelf, addToShelf: addToShelf)
        case .share:
            ShareNotchView(shelf: state.shelf, openShelf: openShelf)
        default:
            NotchModuleContentView()
        }
    }

    private func categoryBar(showsLabels: Bool) -> some View {
        HStack(spacing: 3) {
            ForEach(NexusCategory.allCases) { category in
                navigationButton(category.rawValue.capitalized, icon: category.icon,
                                 selected: router.selectedCategory == category, showsLabel: showsLabels) {
                    guard category != router.selectedCategory,
                          let first = destinations(category).first else { return }
                    select(first)
                }
            }
        }
        .fixedSize()
        .padding(3)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 11))
        .accessibilityLabel("Categories")
    }

    private func navigationButton(_ title: String, icon: String, selected: Bool,
                                  showsLabel: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                if showsLabel { Text(title).lineLimit(1) }
            }
            .font(.callout.weight(selected ? .semibold : .medium))
            .foregroundStyle(selected ? NexusTheme.cyan : .secondary)
            .padding(.horizontal, 9)
            .frame(minWidth: 32, minHeight: 29)
            .background(selected ? NexusTheme.cyan.opacity(0.15) : .clear, in: RoundedRectangle(cornerRadius: 8))
            .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .help(title)
    }

    private func select(_ destination: NotchModuleDestination) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.16)) {
            router.select(destination)
        }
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
    @State private var selection: SettingsSection = .face

    public init() {}

    public var body: some View {
        VStack(alignment: .leading) {
            Picker("Module settings", selection: $selection) {
                ForEach([SettingsSection.face, .mediaBridge, .permissions, .power]) { section in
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

@MainActor public struct NexusPlayback {
    fileprivate let store: MediaStore
    fileprivate let session: MediaSession

    public var id: String { session.id }
    public var appName: String { session.app }
    public var title: String { session.title }
    public var artist: String { session.artist }
    public var bundleIdentifier: String? { MediaStore.bundleIdentifier(for: session) }
    public var audioBundleIdentifier: String? { session.isBrowser ? "com.google.Chrome" : bundleIdentifier }
    public var isPlaying: Bool { session.isPlaying }
    public var shuffled: Bool? { session.shuffled }
    public var favorited: Bool? { session.favorited }
    public var canFavorite: Bool { session.canFavorite }
    public var actionStatus: String { store.actionStatus }

    public func toggleShuffle() { store.command("shuffle", session: session) }
    public func toggleFavorite() { store.command("favorite", session: session) }
    public var duration: Double { session.duration ?? 0 }
    public var position: Double { session.position ?? 0 }
    public var reportedAt: Date { session.reportedAt }
    public var canSeek: Bool { session.canSeek && duration > 0 }
    public var canSkip: Bool { session.canSkip }
    public var volume: Double? { session.canVolume ? session.volume.map { $0 / 100 } : nil }

    public func togglePlayback() { store.command("playpause", session: session) }
    public func previousTrack() { store.command("previous track", session: session) }
    public func nextTrack() { store.command("next track", session: session) }
    public func seek(to seconds: Double) { store.command("seek", session: session, value: seconds) }
    public func setVolume(_ fraction: Double) { store.command("volume", session: session, value: fraction * 100) }
}

@MainActor public struct NexusNowPlaying<Content: View>: View {
    @ObservedObject private var media = EmbeddedServices.shared.media
    private let content: (NexusPlayback?) -> Content

    public init(@ViewBuilder content: @escaping (NexusPlayback?) -> Content) {
        self.content = content
    }

    public var body: some View {
        content(media.selectedSession.map { NexusPlayback(store: media, session: $0) })
            .task(id: media.nativeDiscoveryEnabled) { await media.refreshWhileVisible() }
    }
}

@MainActor public struct NexusHomeMedia: View {
    @ObservedObject private var media = EmbeddedServices.shared.media
    @ObservedObject private var player = EmbeddedServices.player
    @State private var choosing = false
    @AppStorage("nexus.media.reactiveTimeline") private var reactiveTimeline = false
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
            Toggle("Audio-reactive timeline", isOn: $reactiveTimeline)
                .help("Uses the active app’s playback audio while Home is open.")
            Divider()
            ScrollView { MediaView(store: media, compact: true) }.frame(maxHeight: 220)
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.audio]) { result in
            if case .success(let url) = result { player.load(url) }
        }
    }
}
