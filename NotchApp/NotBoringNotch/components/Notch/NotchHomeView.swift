//
//  NotchHomeView.swift
//  NotBoringNotch
//
//  Created by Hugo Persson on 2024-08-18.
//  Modified by Harsh Vardhan Goswami & Richard Kunkli & Mustafa Ramadan
//

import MacNexus
import Combine
import Defaults
import SwiftUI

// MARK: - Music Player Components

struct MusicPlayerView: View {
    @EnvironmentObject var vm: NotchViewModel
    let albumArtNamespace: Namespace.ID

    var body: some View {
        NexusNowPlaying { playback in
            let session = playback
            HStack {
                AlbumArtView(vm: vm, albumArtNamespace: albumArtNamespace, playback: session)
                    .padding(5)
                MusicControlsView(playback: session)
                    .id(session?.id)
                    .drawingGroup()
                    .compositingGroup()
            }
        }
    }
}

struct AlbumArtView: View {
    @ObservedObject var musicManager = MusicManager.shared
    @ObservedObject var vm: NotchViewModel
    let albumArtNamespace: Namespace.ID
    var playback: NexusPlayback? = nil

    private var bundleIdentifier: String? {
        playback == nil ? musicManager.bundleIdentifier : playback?.bundleIdentifier
    }

    private var isPlaying: Bool { playback?.isPlaying ?? musicManager.isPlaying }

    private var artwork: NSImage {
        guard let playback else { return musicManager.albumArt }
        if let bundleIdentifier, bundleIdentifier == musicManager.bundleIdentifier,
           playback.title == musicManager.songTitle {
            return musicManager.albumArt
        }
        if let bundleIdentifier, let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            return NSWorkspace.shared.icon(forFile: url.path)
        }
        return defaultImage
    }

    private func openPlayer() {
        guard playback != nil else { musicManager.openMusicApp(); return }
        guard let bundleIdentifier,
              let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: .init())
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            if Defaults[.lightingEffect] {
                albumArtBackground
            }
            albumArtButton
        }
    }

    private var albumArtBackground: some View {
        Image(nsImage: artwork)
            .resizable()
            .clipped()
            .clipShape(
                RoundedRectangle(
                    cornerRadius: Defaults[.cornerRadiusScaling]
                        ? MusicPlayerImageSizes.cornerRadiusInset.opened
                        : MusicPlayerImageSizes.cornerRadiusInset.closed)
            )
            .aspectRatio(1, contentMode: .fit)
            .scaleEffect(x: 1.3, y: 1.4)
            .rotationEffect(.degrees(92))
            .blur(radius: 40)
            .opacity(isPlaying ? 0.5 : 0)
    }

    private var albumArtButton: some View {
        ZStack {
            Button {
                openPlayer()
            } label: {
                ZStack(alignment:.bottomTrailing) {
                    albumArtImage
                    appIconOverlay
                }
            }
            .buttonStyle(PlainButtonStyle())
            .scaleEffect(isPlaying ? 1 : 0.85)
            
            albumArtDarkOverlay
        }
    }

    private var albumArtDarkOverlay: some View {
        Rectangle()
            .aspectRatio(1, contentMode: .fit)
            .foregroundColor(Color.black)
            .opacity(isPlaying ? 0 : 0.8)
            .blur(radius: 50)
    }
                

    private var albumArtImage: some View {
        Image(nsImage: artwork)
            .resizable()
            .aspectRatio(1, contentMode: .fit)
            .matchedGeometryEffect(id: "albumArt", in: albumArtNamespace)
            .clipped()
            .clipShape(
                RoundedRectangle(
                    cornerRadius: Defaults[.cornerRadiusScaling]
                        ? MusicPlayerImageSizes.cornerRadiusInset.opened
                        : MusicPlayerImageSizes.cornerRadiusInset.closed)
            )
    }

    @ViewBuilder
    private var appIconOverlay: some View {
        if vm.notchState == .open, let bundleIdentifier,
           playback == nil && !musicManager.usingAppIconForArtwork {
            AppIcon(for: bundleIdentifier)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 30, height: 30)
                .offset(x: 10, y: 10)
                .transition(.scale.combined(with: .opacity))
                .zIndex(2)
        }
    }
}

struct MusicControlsView: View {
    @ObservedObject var musicManager = MusicManager.shared
    @EnvironmentObject var vm: NotchViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("nexus.media.reactiveTimeline") private var reactiveTimeline = false
    @ObservedObject var webcamManager = WebcamManager.shared
    var playback: NexusPlayback? = nil
    private var isPlaying: Bool { playback?.isPlaying ?? musicManager.isPlaying }
    private var duration: Double { playback?.duration ?? musicManager.songDuration }

    private func metadata(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Unknown" : value
    }
    @State private var sliderValue: Double = 0
    @State private var dragging: Bool = false
    @State private var lastSeek: Date = .distantPast
    @Default(.musicControlSlots) private var slotConfig
    @Default(.musicControlSlotLimit) private var slotLimit

    var body: some View {
        VStack(alignment: .leading) {
            songInfoAndSlider
            slotToolbar
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var songInfoAndSlider: some View {
        GeometryReader { geo in
            VStack(alignment: .leading, spacing: 4) {
                songInfo(width: geo.size.width)
                musicSlider
            }
        }
        .padding(.top, 10)
        .padding(.leading, 5)
    }

    private var songHue: Double {
        let title = playback?.title ?? musicManager.songTitle
        let artist = playback?.artist ?? musicManager.artistName
        let matchesArtwork = playback == nil || (title == musicManager.songTitle && artist == musicManager.artistName)
        if matchesArtwork, let rgb = musicManager.avgColor?.usingColorSpace(.deviceRGB),
           rgb.saturationComponent > 0.12 {
            return Double(rgb.hueComponent)
        }
        let seed = (title + "|" + artist).utf8.reduce(UInt32(2166136261)) { ($0 ^ UInt32($1)) &* 16777619 }
        return Double(seed % 360) / 360
    }

    private func songInfo(width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            MarqueeText(
                .constant(metadata(playback?.title ?? musicManager.songTitle)), font: .headline, nsFont: .headline, textColor: .white,
                frameWidth: width)
            MarqueeText(
                .constant(metadata(playback?.artist ?? musicManager.artistName)),
                font: .headline,
                nsFont: .headline,
                textColor: Defaults[.playerColorTinting]
                    ? (musicManager.avgColor.map { Color(nsColor: $0)
                        .withMinimumBrightness(0.6) } ?? .gray) : .gray,
                frameWidth: width
            )
            .fontWeight(.medium)
            if let playback {
                Text(playback.actionStatus.isEmpty ? playback.appName : playback.actionStatus)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .help(playback.actionStatus.isEmpty ? playback.appName : playback.actionStatus)
            }
            if Defaults[.enableLyrics], playback == nil {
                TimelineView(.animation(minimumInterval: 0.25)) { timeline in
                    let currentElapsed: Double = musicManager.estimatedPlaybackPosition(at: timeline.date)
                    let line: String = {
                        if musicManager.isFetchingLyrics { return "Loading lyrics…" }
                        if !musicManager.syncedLyrics.isEmpty {
                            return musicManager.lyricLine(at: currentElapsed)
                        }
                        let trimmed = musicManager.currentLyrics.trimmingCharacters(in: .whitespacesAndNewlines)
                        return trimmed.isEmpty ? "No lyrics found" : trimmed.replacingOccurrences(of: "\n", with: " ")
                    }()
                    let isPersian = line.unicodeScalars.contains { scalar in
                        let v = scalar.value
                        return v >= 0x0600 && v <= 0x06FF
                    }
                    MarqueeText(
                        .constant(line),
                        font: .subheadline,
                        nsFont: .subheadline,
                        textColor: musicManager.isFetchingLyrics ? .gray.opacity(0.7) : .gray,
                        frameWidth: width
                    )
                    .font(isPersian ? .custom("Vazirmatn-Regular", size: NSFont.preferredFont(forTextStyle: .subheadline).pointSize) : .subheadline)
                    .lineLimit(1)
                    .opacity(musicManager.isPlaying ? 1 : 0)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
    }

    private var musicSlider: some View {
        // A fixed interval, also while paused. The Seek Settle Window only ends on a tick, so a
        // paused or sparse schedule would leave a seek target on screen after a paused seek (#23).
        let meterEnabled = reactiveTimeline && isPlaying && !reduceMotion
        let audioSource = playback == nil ? musicManager.bundleIdentifier : playback?.audioBundleIdentifier
        return TimelineView(.animation(minimumInterval: isPlaying && !reduceMotion ? 1.0 / 30 : 0.1)) { timeline in
            MusicSliderView(
                sliderValue: $sliderValue,
                duration: duration,
                lastSeek: $lastSeek,
                color: musicManager.avgColor,
                dragging: $dragging,
                currentDate: timeline.date,
                timestampDate: playback?.reportedAt ?? musicManager.timestampDate,
                elapsedTime: playback?.position ?? musicManager.elapsedTime,
                playbackRate: playback == nil ? musicManager.playbackRate : 1,
                isPlaying: isPlaying,
                ribbonHue: songHue,
                animateRibbon: isPlaying && !reduceMotion,
                meterEnabled: meterEnabled,
                audioSource: meterEnabled ? audioSource : nil
            ) { newValue in
                if let playback {
                    if playback.canSeek { playback.seek(to: newValue) }
                } else {
                    musicManager.seek(to: newValue)
                }
            }
            .allowsHitTesting(playback?.canSeek ?? (duration > 0))
            .padding(.top, 5)
            .frame(height: 36)
        }
    }

    private var slotToolbar: some View {
        let slots = activeSlots
        return HStack(spacing: 6) {
            ForEach(Array(slots.enumerated()), id: \.offset) { index, slot in
                slotView(for: slot)
                    .disabled(!supports(slot))
                    .opacity(supports(slot) ? 1 : 0.35)
                    .frame(alignment: .center)
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private var activeSlots: [MusicControlButton] {
        let sanitizedLimit = min(
            max(slotLimit, MusicControlButton.minSlotCount),
            MusicControlButton.maxSlotCount
        )
        let padded = slotConfig.padded(to: sanitizedLimit, filler: .none)
        let result = Array(padded.prefix(sanitizedLimit))
        // If calendar and camera are both visible alongside music, hide the edge slots
        let shouldHideEdges = Defaults[.showCalendar] && Defaults[.showMirror] && webcamManager.cameraAvailable && vm.isCameraExpanded
        if shouldHideEdges && result.count >= 5 {
            return Array(result.dropFirst().dropLast())
        }

        return result
    }

    private func supports(_ slot: MusicControlButton) -> Bool {
        guard let playback else { return true }
        switch slot {
        case .previous, .next: return playback.canSkip
        case .goBackward, .goForward: return playback.canSeek
        case .shuffle: return playback.shuffled != nil
        case .favorite: return playback.canFavorite
        case .repeatMode: return false
        case .volume: return playback.volume != nil
        case .playPause, .none: return true
        }
    }

    private func skip(seconds: Double) {
        if let playback {
            playback.seek(to: min(playback.duration, max(0, playback.position + seconds)))
        } else {
            musicManager.skip(seconds: seconds)
        }
    }

    @ViewBuilder
    private func slotView(for slot: MusicControlButton) -> some View {
        switch slot {
        case .shuffle:
            let shuffled = playback?.shuffled ?? musicManager.isShuffled
            HoverButton(icon: "shuffle", iconColor: shuffled ? .red : .primary, scale: .medium) {
                if let playback { playback.toggleShuffle() } else { musicManager.toggleShuffle() }
            }
            .help(shuffled ? "Turn shuffle off" : "Shuffle the current queue")
        case .previous:
            HoverButton(icon: "backward.fill", scale: .medium) {
                if let playback { playback.previousTrack() } else { musicManager.previousTrack() }
            }
        case .playPause:
            HoverButton(icon: isPlaying ? "pause.fill" : "play.fill", scale: .large) {
                if let playback { playback.togglePlayback() } else { musicManager.togglePlay() }
            }
        case .next:
            HoverButton(icon: "forward.fill", scale: .medium) {
                if let playback { playback.nextTrack() } else { musicManager.nextTrack() }
            }
        case .repeatMode:
            HoverButton(icon: repeatIcon, iconColor: repeatIconColor, scale: .medium) {
                MusicManager.shared.toggleRepeat()
            }
        case .volume:
            VolumeControlView(playback: playback)
        case .favorite:
            if let playback {
                let favorite = playback.favorited == true
                HoverButton(icon: favorite ? "heart.fill" : "heart", iconColor: favorite ? .red : .primary, scale: .medium) {
                    playback.toggleFavorite()
                }
                .help(playback.appName == "Spotify" ? "Toggle Liked Songs in Spotify" : (favorite ? "Remove from Favorites" : "Add to Favorites"))
            } else {
                FavoriteControlButton()
            }
        case .goBackward:
            HoverButton(icon: "gobackward.15", scale: .medium) {
                skip(seconds: -15)
            }
        case .goForward:
            HoverButton(icon: "goforward.15", scale: .medium) {
                skip(seconds: 15)
            }
        case .none:
            Color.clear.frame(height: 1)
        }
    }

    private var repeatIcon: String {
        switch musicManager.repeatMode {
        case .off:
            return "repeat"
        case .all:
            return "repeat"
        case .one:
            return "repeat.1"
        }
    }

    private var repeatIconColor: Color {
        switch musicManager.repeatMode {
        case .off:
            return .primary
        case .all, .one:
            return .red
        }
    }
}

struct FavoriteControlButton: View {
    @ObservedObject var musicManager = MusicManager.shared

    var body: some View {
        HoverButton(icon: iconName, iconColor: iconColor, scale: .medium) {
            MusicManager.shared.toggleFavoriteTrack()
        }
        .disabled(!musicManager.canFavoriteTrack)
        .opacity(musicManager.canFavoriteTrack ? 1 : 0.35)
    }

    private var iconName: String {
        musicManager.isFavoriteTrack ? "heart.fill" : "heart"
    }

    private var iconColor: Color {
        musicManager.isFavoriteTrack ? .red : .primary
    }
}

private extension Array where Element == MusicControlButton {
    func padded(to length: Int, filler: MusicControlButton) -> [MusicControlButton] {
        if count >= length { return self }
        return self + Array(repeating: filler, count: length - count)
    }
}

// MARK: - Volume Control View

struct VolumeControlView: View {
    @ObservedObject var musicManager = MusicManager.shared
    var playback: NexusPlayback? = nil

    private var supportsVolume: Bool {
        playback == nil ? musicManager.volumeControlSupported : playback?.volume != nil
    }

    private func setVolume(_ fraction: Double) {
        if let playback { playback.setVolume(fraction) } else { musicManager.setVolume(to: fraction) }
    }

    @State private var volumeSliderValue: Double = 0.5
    @State private var dragging: Bool = false
    @State private var showVolumeSlider: Bool = false
    @State private var lastVolumeUpdateTime: Date = Date.distantPast
    private let volumeUpdateThrottle: TimeInterval = 0.1
    
    var body: some View {
        HStack(spacing: 4) {
            Button(action: {
                if supportsVolume {
                    withAnimation(.easeInOut(duration: 0.12)) {
                        showVolumeSlider.toggle()
                    }
                }
            }) {
                Image(systemName: volumeIcon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(supportsVolume ? .white : .gray)
            }
            .buttonStyle(PlainButtonStyle())
            .disabled(!supportsVolume)
            .frame(width: 24)

            if showVolumeSlider && supportsVolume {
                CustomSlider(
                    displayed: volumeSliderValue,
                    seekValue: $volumeSliderValue,
                    range: 0.0...1.0,
                    color: .white,
                    dragging: $dragging,
                    lastSeek: .constant(Date.distantPast),
                    onValueChange: { newValue in
                        setVolume(newValue)
                    },
                    onDragChange: { newValue in
                        let now = Date()
                        if playback == nil && now.timeIntervalSince(lastVolumeUpdateTime) > volumeUpdateThrottle {
                            setVolume(newValue)
                            lastVolumeUpdateTime = now
                        }
                    }
                )
                .frame(width: 48, height: 8)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .clipped()
        .onReceive(musicManager.$volume) { volume in
            if playback == nil && !dragging {
                volumeSliderValue = volume
            }
        }
        .onChange(of: playback?.volume, initial: true) { _, volume in
            if let volume, !dragging { volumeSliderValue = volume }
        }
        .onChange(of: supportsVolume) { _, supported in
            if !supported {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showVolumeSlider = false
                }
            }
        }
        .onChange(of: showVolumeSlider) { _, isShowing in
            if isShowing && playback == nil {
                // Sync volume from app when slider appears
                Task {
                    await MusicManager.shared.syncVolumeFromActiveApp()
                }
            }
        }
        .onDisappear {
            // volumeUpdateTask?.cancel() // No longer needed
        }
    }
    
    
    private var volumeIcon: String {
        if !supportsVolume {
            return "speaker.slash"
        } else if volumeSliderValue == 0 {
            return "speaker.slash.fill"
        } else if volumeSliderValue < 0.33 {
            return "speaker.1.fill"
        } else if volumeSliderValue < 0.66 {
            return "speaker.2.fill"
        } else {
            return "speaker.3.fill"
        }
    }
}

// MARK: - Main View

struct NotchHomeView: View {
    @State private var showsMedia = false
    @EnvironmentObject var vm: NotchViewModel
    @ObservedObject var webcamManager = WebcamManager.shared
    @ObservedObject var batteryModel = BatteryStatusViewModel.shared
    @ObservedObject var coordinator = NotchViewCoordinator.shared
    let albumArtNamespace: Namespace.ID

    var body: some View {
        Group {
            mainContent
        }
        // simplified: use a straightforward opacity transition
        .transition(.opacity)
    }

    private var shouldShowCamera: Bool {
        Defaults[.showMirror] && webcamManager.cameraAvailable && vm.isCameraExpanded
    }

    private var mainContent: some View {
        HStack(alignment: .top, spacing: (shouldShowCamera && Defaults[.showCalendar]) ? 10 : 15) {
            VStack(alignment: .leading, spacing: 2) {
                MusicPlayerView(albumArtNamespace: albumArtNamespace)
                Button { showsMedia.toggle() } label: {
                    Label("Media", systemImage: "music.note.list")
                }
                .buttonStyle(.borderless)
                .popover(isPresented: $showsMedia) {
                    NexusHomeMedia().padding().frame(width: 420)
                        .onAppear { SharingStateManager.shared.beginInteraction() }
                        .onDisappear { SharingStateManager.shared.endInteraction() }
                }
            }

            if Defaults[.showCalendar] {
                CalendarView()
                    .frame(width: shouldShowCamera ? 170 : 215)
                    .onHover { isHovering in
                        vm.isHoveringCalendar = isHovering
                    }
                    .environmentObject(vm)
                    .transition(.opacity)
            }

            if shouldShowCamera {
                CameraPreviewView(webcamManager: webcamManager)
                    .scaledToFit()
                    .opacity(vm.notchState == .closed ? 0 : 1)
                    .blur(radius: vm.notchState == .closed ? 20 : 0)
                    .animation(.interactiveSpring(response: 0.32, dampingFraction: 0.76, blendDuration: 0), value: shouldShowCamera)
            }
        }
        .transition(.asymmetric(insertion: .opacity.combined(with: .move(edge: .top)), removal: .opacity))
        .blur(radius: vm.notchState == .closed ? 30 : 0)
    }
}

struct MusicSliderView: View {
    @Binding var sliderValue: Double
    let duration: Double
    @Binding var lastSeek: Date
    var color: NSColor?
    @Binding var dragging: Bool
    let currentDate: Date
    let timestampDate: Date
    let elapsedTime: Double
    let playbackRate: Double
    let isPlaying: Bool
    let ribbonHue: Double
    let animateRibbon: Bool
    let meterEnabled: Bool
    let audioSource: String?
    var onValueChange: (Double) -> Void

    @State private var waveform: [CGFloat] = []
    @State private var audioColor: Color?
    @State private var meterStatus: String?

    private var trackColor: Color {
        switch Defaults[.sliderColor] {
        case .albumArt: Color(nsColor: color ?? .white).withMinimumBrightness(0.6)
        case .accent: .effectiveAccent
        default: .white
        }
    }

    private func listen(to source: String?) async {
        waveform = []
        audioColor = nil
        meterStatus = source == nil && meterEnabled ? "Audio levels are unavailable for this player." : nil
        guard let source else { return }

        // A player can announce playback before macOS lists its audio process.
        for attempt in 0..<4 {
            guard !Task.isCancelled else { return }
            do {
                let meter = try await PlaybackAudioMeter.open(bundleIdentifier: source)
                while !Task.isCancelled {
                    let reading = meter.reading()
                    let level = reading.level < 0.05 ? 0 : reading.level
                    waveform = Array((waveform + [CGFloat(level)]).suffix(42))
                    audioColor = level > 0
                        ? Color(hue: Double(0.68 + reading.bass * 0.38).truncatingRemainder(dividingBy: 1),
                                saturation: Double(0.38 + 0.36 * level),
                                brightness: Double(0.78 + 0.22 * level))
                        : nil
                    try await Task.sleep(for: .milliseconds(42))
                }
                return
            } catch is CancellationError {
                return
            } catch PlaybackAudioMeter.MeterError.noAudioProcess where attempt < 3 {
                try? await Task.sleep(for: .milliseconds(700))
            } catch {
                guard !Task.isCancelled else { return }
                meterStatus = error.localizedDescription
                return
            }
        }
    }

    /// What the slider draws. Derived while rendering, never stored: the timeline ticks up to
    /// ten times a second, and writing this back into state was a per-frame state update
    /// (issue #19).
    private var displayedPosition: Double {
        EstimatedPosition(
            reportedAt: timestampDate,
            elapsedTime: elapsedTime,
            duration: duration,
            playbackRate: playbackRate,
            isPlaying: isPlaying
        )
        .displayed(at: currentDate, seekTarget: sliderValue, isDragging: dragging, lastSeek: lastSeek)
    }

    var body: some View {
        VStack {
            CustomSlider(
                displayed: displayedPosition,
                seekValue: $sliderValue,
                range: 0...duration,
                color: meterEnabled ? audioColor ?? trackColor : trackColor,
                dragging: $dragging,
                lastSeek: $lastSeek,
                waveform: meterEnabled && !dragging ? waveform : [],
                showsPlayhead: true,
                onValueChange: onValueChange
            )
            .frame(height: 16, alignment: .center)
            .background {
                if duration > 0 || isPlaying {
                    PlaybackRibbon(hue: ribbonHue, phase: animateRibbon ? displayedPosition : 0,
                                   energy: meterEnabled ? Double(waveform.last ?? 0) : 0.42)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }

            HStack {
                Text(timeString(from: displayedPosition))
                Spacer()
                if let meterStatus {
                    Image(systemName: "waveform.slash")
                        .help(meterStatus)
                        .accessibilityLabel(meterStatus)
                }
                Text(timeString(from: duration))
            }
            .fontWeight(.medium)
            .foregroundColor(
                Defaults[.playerColorTinting]
                    ? (color.map { Color(nsColor: $0).withMinimumBrightness(0.6) } ?? .gray) : .gray
            )
            .font(.caption)
        }
        .task(id: audioSource) { await listen(to: audioSource) }
    }

    func timeString(from seconds: Double) -> String {
        let totalMinutes = Int(seconds) / 60
        let remainingSeconds = Int(seconds) % 60
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, remainingSeconds)
        } else {
            return String(format: "%d:%02d", minutes, remainingSeconds)
        }
    }
}

private struct PlaybackRibbon: View {
    let hue: Double
    let phase: Double
    let energy: Double

    var body: some View {
        Canvas { context, size in
            let colors = [0.0, 0.10, 0.22, 0.04].map {
                Color(hue: (hue + $0).truncatingRemainder(dividingBy: 1),
                      saturation: 0.86, brightness: 1)
            }
            let shading = GraphicsContext.Shading.linearGradient(
                Gradient(colors: colors), startPoint: .zero,
                endPoint: CGPoint(x: size.width, y: 0))
            for layer in 0..<2 {
                var ribbon = Path()
                for step in 0...64 {
                    let x = Double(step) / 64
                    let envelope = sin(.pi * x)
                    let wave = sin(x * 12 + phase * 3 + Double(layer) * 1.7)
                    let y = size.height * (0.5 + envelope * wave * (0.09 + 0.32 * min(1, energy)))
                    let point = CGPoint(x: x * size.width, y: y)
                    if step == 0 { ribbon.move(to: point) } else { ribbon.addLine(to: point) }
                }
                var glow = context
                glow.addFilter(.blur(radius: 2))
                glow.stroke(ribbon, with: shading, lineWidth: 3)
                context.stroke(ribbon, with: shading, lineWidth: layer == 0 ? 1.6 : 1)
            }
        }
    }
}

struct CustomSlider: View {
    /// The value the slider draws. It is never written, so a caller may pass a value it
    /// derived while rendering (issue #19).
    var displayed: Double
    /// The value the slider writes while the user drags, and the position a seek targets.
    @Binding var seekValue: Double
    var range: ClosedRange<Double>
    var color: Color = .white
    @Binding var dragging: Bool
    @Binding var lastSeek: Date
    var waveform: [CGFloat] = []
    var showsPlayhead = false
    var onValueChange: ((Double) -> Void)?
    var onDragChange: ((Double) -> Void)?

    private func filledWave(width: CGFloat, height: CGFloat) -> some View {
        Canvas { context, size in
            let baseline = size.height / 2
            let step = size.width / CGFloat(waveform.count - 1)
            var area = Path()
            area.move(to: CGPoint(x: 0, y: baseline))
            var previous = CGPoint(x: 0, y: baseline)
            for (index, level) in waveform.enumerated() {
                let x = CGFloat(index) * step
                let taper = min(1, x / 8, (size.width - x) / 8)
                let point = CGPoint(x: x, y: baseline - level * taper * (baseline - 1))
                let middle = (previous.x + point.x) / 2
                area.addCurve(to: point, control1: CGPoint(x: middle, y: previous.y),
                              control2: CGPoint(x: middle, y: point.y))
                previous = point
            }
            area.closeSubpath()
            context.fill(area, with: .linearGradient(
                Gradient(colors: [color, color.opacity(0.35)]),
                startPoint: .zero, endPoint: CGPoint(x: 0, y: baseline)
            ))
        }
        .frame(width: width, height: height)
    }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = CGFloat(dragging ? 9 : 5)
            let rangeSpan = range.upperBound - range.lowerBound

            let progress = rangeSpan == .zero ? 0 : (displayed - range.lowerBound) / rangeSpan
            let filledTrackWidth = min(max(progress, 0), 1) * width

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.gray.opacity(0.36))
                    .frame(height: showsPlayhead ? 2 : height)

                Capsule()
                    .fill(color)
                    .frame(width: filledTrackWidth, height: showsPlayhead ? 2 : height)

                if waveform.count > 1, filledTrackWidth > 1 {
                    filledWave(width: filledTrackWidth, height: geometry.size.height)
                        .allowsHitTesting(false)
                }
                if showsPlayhead && rangeSpan > 0 {
                    Circle()
                        .fill(.white)
                        .frame(width: 8, height: 8)
                        .offset(x: min(max(0, filledTrackWidth - 4), max(0, width - 8)))
                }
            }
            .frame(height: geometry.size.height)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        guard width > 0, rangeSpan > 0 else { return }
                        dragging = true
                        let rawValue = range.lowerBound + Double(gesture.location.x / width) * rangeSpan
                        let newValue = min(max(rawValue, range.lowerBound), range.upperBound)
                        seekValue = newValue
                        onDragChange?(newValue)
                    }
                    .onEnded { _ in
                        guard dragging else { return }
                        lastSeek = Date()
                        dragging = false
                        onValueChange?(seekValue)
                    }
            )
        }
    }
}
