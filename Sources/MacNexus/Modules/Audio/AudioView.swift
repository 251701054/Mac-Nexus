import SwiftUI

struct AudioView: View {
    @ObservedObject var media: MediaStore
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Audio sessions", systemImage: "waveform").font(.headline)
                Spacer()
                Button { media.refresh() } label: { Label("Refresh", systemImage: "arrow.clockwise") }
                    .disabled(media.refreshing)
            }
            if media.sessions.isEmpty {
                ContentUnavailableView("No active sessions", systemImage: "speaker.wave.2", description: Text("Open a supported player, then refresh."))
            }
            ForEach(media.sessions) { session in
                HStack {
                    Image(systemName: session.isPlaying ? "waveform" : "speaker")
                    VStack(alignment: .leading) {
                        Text(session.app).bold()
                        Text(session.title).lineLimit(1).font(.caption)
                    }
                    Spacer()
                    if session.canVolume, let level = session.volume {
                        Slider(value: Binding(get: { level }, set: { media.command("volume", session: session, value: $0) }), in: 0...100)
                            .frame(maxWidth: 135).accessibilityLabel("Volume for \(session.app)")
                    }
                }.padding(10).background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 10))
            }
            if !media.status.isEmpty { Text(media.status).font(.caption).foregroundStyle(.secondary) }
        }
    }
}
