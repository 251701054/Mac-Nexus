import SwiftUI

struct NotchContainerView: View {
    @ObservedObject var island: IslandController
    @EnvironmentObject var state: NexusState
    @EnvironmentObject var machine: NotchStateMachine
    @EnvironmentObject var prefs: NotchPreferences
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var topEarRadius: CGFloat {
        switch machine.state {
        case .idle: 4
        case .compact, .liveActivity: 12
        default: 18
        }
    }

    private var bottomRadius: CGFloat {
        switch machine.state {
        case .idle: 12
        case .compact, .liveActivity: 18
        case .expanded, .dragAndDrop, .authentication: 24
        case .fullWorkspace: 28
        }
    }

    var body: some View {
        let shape = NotchShape(topCornerRadius: topEarRadius, bottomCornerRadius: bottomRadius)
        ZStack {
            LinearGradient(
                colors: machine.state.isOpen ? [NexusTheme.notchBlack, Color(white: 0.11)] : [NexusTheme.notchBlack],
                startPoint: .top,
                endPoint: .bottom
            )
                .clipShape(shape)
                .overlay(
                    shape
                        .stroke(
                            machine.state == .idle ? Color.clear : Color.white.opacity(0.11),
                            lineWidth: 1
                        )
                )

            Group {
                switch machine.state {
                case .idle:
                    IdleNotchView(metrics: island.metrics)
                case .compact, .liveActivity:
                    CompactNotchView(media: state.media, system: state.system, face: state.face, metrics: island.metrics)
                case .dragAndDrop:
                    DragDropNotchView()
                case .authentication:
                    AuthNotchView()
                case .expanded, .fullWorkspace:
                    ExpandedNotchView()
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(shape)
        .dropDestination(for: URL.self) { urls, _ in
            state.shelf.add(urls)
            state.notchRouter.select(.module(.shelf))
            machine.endDragAndDrop()
            return !urls.isEmpty
        }
        .animation(
            reduceMotion || prefs.animationSpeed <= 0 ? nil : .spring(response: 0.34 / max(0.4, prefs.animationSpeed), dampingFraction: 0.84),
            value: machine.state
        )
    }
}
