import SwiftUI

@MainActor final class NotchStateMachine: ObservableObject {
    @Published private(set) var state: NotchVisualState = .idle
    @Published private(set) var activeLiveActivity: LiveActivityKind?
    @Published var isHovering = false
    @Published var isDragging = false
    @Published var isTextInputActive = false
    @Published var isSharingPickerOpen = false

    private var hoverTask: Task<Void, Never>?
    private var collapseTask: Task<Void, Never>?
    private var transientTask: Task<Void, Never>?
    private let preferences: NotchPreferences

    init(preferences: NotchPreferences) {
        self.preferences = preferences
    }

    var canAutoCollapse: Bool {
        !preferences.pinExpanded && !isDragging && !isTextInputActive && !isSharingPickerOpen
    }

    func setLiveActivity(_ activity: LiveActivityKind?) {
        activeLiveActivity = activity
        if state == .idle, activity != nil {
            transition(to: .compact)
        } else if (state == .compact || state == .liveActivity), activity == nil, !isHovering {
            transition(to: .idle)
        }
    }

    func hoverEntered(beforeExpand: @escaping () -> Void = {}) {
        isHovering = true
        collapseTask?.cancel()
        guard preferences.hoverExpansionEnabled, state.isCollapsedOrCompact else { return }
        hoverTask?.cancel()
        let delay = max(0.02, preferences.hoverDelay)
        hoverTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard !Task.isCancelled, isHovering, state.isCollapsedOrCompact else { return }
            beforeExpand()
            transition(to: .expanded)
        }
    }

    func hoverExited() {
        isHovering = false
        hoverTask?.cancel()
        scheduleAutoCollapseIfAllowed()
    }

    func scheduleAutoCollapseIfAllowed() {
        collapseTask?.cancel()
        guard canAutoCollapse, state.isOpen, !isHovering else { return }
        let delay = max(0.1, preferences.collapseDelay)
        collapseTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard !Task.isCancelled, canAutoCollapse, !isHovering else { return }
            collapseToRestingState()
        }
    }

    func toggleExpanded() {
        hoverTask?.cancel()
        collapseTask?.cancel()
        if state == .expanded || state == .fullWorkspace {
            isTextInputActive = false
            collapseToRestingState()
        } else {
            transition(to: .expanded)
        }
    }

    func openFromGesture() {
        hoverTask?.cancel()
        collapseTask?.cancel()
        transition(to: .expanded)
    }

    func expandFullWorkspace() {
        hoverTask?.cancel()
        collapseTask?.cancel()
        transition(to: .fullWorkspace)
    }

    func beginDragAndDrop() {
        hoverTask?.cancel()
        collapseTask?.cancel()
        isDragging = true
        transition(to: .dragAndDrop)
    }

    func endDragAndDrop() {
        isDragging = false
        if !isHovering && canAutoCollapse {
            scheduleAutoCollapseIfAllowed()
        } else if state == .dragAndDrop {
            transition(to: .expanded)
        }
    }

    func showAuthentication(autoDismissAfter seconds: Double? = nil) {
        hoverTask?.cancel()
        collapseTask?.cancel()
        transientTask?.cancel()
        transition(to: .authentication)
        if let seconds {
            transientTask = Task {
                try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                guard !Task.isCancelled else { return }
                if state == .authentication && !isHovering {
                    collapseToRestingState()
                }
            }
        }
    }

    func flashLiveActivity(_ activity: LiveActivityKind, duration: Double = 3.0) {
        activeLiveActivity = activity
        if state.isCollapsedOrCompact {
            transition(to: .liveActivity)
            transientTask?.cancel()
            transientTask = Task {
                try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
                guard !Task.isCancelled else { return }
                if state == .liveActivity {
                    transition(to: activeLiveActivity == nil ? .idle : .compact)
                }
            }
        }
    }

    func forceCollapse() {
        hoverTask?.cancel()
        collapseTask?.cancel()
        transientTask?.cancel()
        isTextInputActive = false
        isDragging = false
        collapseToRestingState()
    }

    func collapseToRestingState() {
        transition(to: activeLiveActivity == nil ? .idle : .compact)
    }

    func transition(to next: NotchVisualState) {
        guard state != next else { return }
        state = next
    }
}
