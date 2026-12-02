import SwiftUI

struct IdleNotchView: View {
    @EnvironmentObject var state: NexusState
    let metrics: PhysicalNotchMetrics?

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.clear
            if metrics?.hasPhysicalNotch == false {
                HStack(spacing: 6) {
                    Circle()
                        .fill(state.face.cameraRunning ? NexusTheme.mint : NexusTheme.violet.opacity(0.85))
                        .frame(width: 6, height: 6)
                    Text("MAC NEXUS")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(1.1)
                        .foregroundStyle(.white.opacity(0.85))
                }
                .padding(.bottom, 5)
            } else if state.face.cameraRunning || state.media.sessions.contains(where: { $0.isPlaying }) {
                Capsule()
                    .fill(state.face.cameraRunning ? NexusTheme.mint : NexusTheme.cyan)
                    .frame(width: 24, height: 2)
                    .padding(.bottom, 2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            state.notchMachine.toggleExpanded()
        }
        .accessibilityLabel("Mac Nexus Notch")
    }
}
