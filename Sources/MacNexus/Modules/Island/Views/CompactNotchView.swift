import SwiftUI

struct CompactNotchView: View {
    @EnvironmentObject var state: NexusState
    @EnvironmentObject var machine: NotchStateMachine
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject var media: MediaStore
    @ObservedObject var system: SystemStore
    @ObservedObject var face: FaceStore
    let metrics: PhysicalNotchMetrics?

    var playingSessions: [MediaSession] {
        media.sessions.filter(\.isPlaying)
    }

    var body: some View {
        let notchGap = metrics?.hasPhysicalNotch == true ? (metrics?.notchRect.width ?? 180) + 12 : 16
        HStack(spacing: 0) {
            // Left Wing
            HStack(spacing: 6) {
                if face.cameraRunning {
                    Image(systemName: "faceid")
                        .foregroundStyle(NexusTheme.mint)
                    Text("Cam")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                } else if let first = playingSessions.first ?? media.sessions.first {
                    Image(systemName: first.isPlaying ? "music.note" : "pause.fill")
                        .font(.caption2)
                        .foregroundStyle(first.isPlaying ? NexusTheme.violet : .secondary)
                    Text(first.title)
                        .font(.caption2.weight(.medium))
                        .lineLimit(1)
                        .foregroundStyle(.white)
                    if media.sessions.count > 1 {
                        Text("\(media.sessions.count)")
                            .font(.system(size: 9, weight: .bold))
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(NexusTheme.violet, in: Capsule())
                            .foregroundStyle(.white)
                    }
                } else if case .timer(let label, let sec) = machine.activeLiveActivity {
                    Image(systemName: "timer")
                        .font(.caption2)
                        .foregroundStyle(NexusTheme.cyan)
                    Text("\(label) \(sec)s")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.white)
                } else {
                    Image(systemName: "circle.hexagongrid.fill")
                        .font(.caption2)
                        .foregroundStyle(NexusTheme.violet)
                    Text("Nexus")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 14)
            .contentShape(Rectangle())
            .onTapGesture {
                state.notchRouter.select(.module(face.cameraRunning ? .face : .media))
                machine.openFromGesture()
            }
            .accessibilityAction(named: Text(face.cameraRunning ? "Open Face" : "Open Media")) {
                state.notchRouter.select(.module(face.cameraRunning ? .face : .media))
                machine.openFromGesture()
            }

            // Physical camera housing spacer
            Color.clear
                .frame(width: notchGap)
                .contentShape(Rectangle())
                .onTapGesture { machine.openFromGesture() }

            // Right Wing
            HStack(spacing: 8) {
                if !playingSessions.isEmpty {
                    NotchWaveformView(
                        active: state.power.allowsContinuousVisualizers && !reduceMotion
                    )
                }
                if let battery = system.battery {
                    HStack(spacing: 3) {
                        Image(systemName: system.charging ? "bolt.fill" : "battery.75percent")
                            .font(.caption2)
                            .foregroundStyle(system.charging ? NexusTheme.mint : .white.opacity(0.85))
                        Text("\(battery)%")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.white.opacity(0.9))
                    }
                } else {
                    Text(system.thermal)
                        .font(.caption2)
                        .foregroundStyle(NexusTheme.cyan)
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.trailing, 14)
            .contentShape(Rectangle())
            .onTapGesture {
                state.notchRouter.select(.module(.energy))
                machine.openFromGesture()
            }
            .accessibilityAction(named: Text("Open Energy")) {
                state.notchRouter.select(.module(.energy))
                machine.openFromGesture()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct NotchWaveformView: View {
    let active: Bool
    @State private var phase = false

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<4, id: \.self) { i in
                RoundedRectangle(cornerRadius: 1)
                    .fill(i % 2 == 0 ? NexusTheme.violet : NexusTheme.cyan)
                    .frame(width: 2.5, height: barHeight(index: i))
            }
        }
        .frame(height: 14)
        .onAppear {
            guard active else { return }
            withAnimation(.easeInOut(duration: 0.45).repeatForever(autoreverses: true)) {
                phase.toggle()
            }
        }
        .onChange(of: active) { _, nowActive in
            if nowActive {
                withAnimation(.easeInOut(duration: 0.45).repeatForever(autoreverses: true)) {
                    phase.toggle()
                }
            } else {
                phase = false
            }
        }
    }

    private func barHeight(index: Int) -> CGFloat {
        guard active else { return 6 }
        let base: [CGFloat] = phase ? [12, 6, 14, 8] : [5, 13, 7, 11]
        return base[index % base.count]
    }
}
