import SwiftUI
import AppKit
import Combine

@MainActor final class IslandController: ObservableObject {
    @Published private(set) var metrics: PhysicalNotchMetrics?

    private var window: NotchWindow?
    private var interactionManager: NotchInteractionManager?
    private var cancellables = Set<AnyCancellable>()
    private weak var state: NexusState?
    private var screenObserver: NSObjectProtocol?
    private var wakeObserver: NSObjectProtocol?
    private var workspaceObserver: NSObjectProtocol?

    func start(state: NexusState) {
        guard window == nil else {
            refreshGeometry(animated: false)
            return
        }
        self.state = state

        let screen = NotchGeometry.preferredScreen() ?? NSScreen.main
        guard let screen else { return }
        let initialMetrics = NotchGeometry.metrics(for: screen)
        self.metrics = initialMetrics

        let initialRect = NotchGeometry.targetRect(
            for: state.notchMachine.state,
            metrics: initialMetrics,
            expandedSize: CGSize(width: state.preferences.expandedWidth, height: state.preferences.expandedHeight),
            destination: state.notchRouter.destination,
            virtualNotchEnabled: state.preferences.virtualNotchOnNonNotchDisplays
        )

        let panel = NotchWindow(contentRect: initialRect)
        let rootView = AnyView(
            NotchContainerView(island: self)
                .environmentObject(state)
                .environmentObject(state.notchMachine)
                .environmentObject(state.notchRouter)
                .environmentObject(state.preferences)
                .preferredColorScheme(.dark)
        )
        let hosting = NotchHostingView(rootView: rootView)
        hosting.frame = NSRect(origin: .zero, size: initialRect.size)
        hosting.autoresizingMask = [.width, .height]
        hosting.onHoverChanged = { [weak self, weak state] hovering in
            Task { @MainActor in
                guard let state else { return }
                if hovering {
                    state.notchMachine.hoverEntered { [weak self] in
                        self?.selectPreview(at: NSEvent.mouseLocation.x)
                    }
                } else {
                    state.notchMachine.hoverExited()
                }
            }
        }
        panel.contentView = hosting
        panel.onEscapePressed = { [weak state] in
            state?.notchMachine.forceCollapse()
        }

        let manager = NotchInteractionManager(
            stateMachine: state.notchMachine,
            window: panel,
            metricsProvider: { [weak self] in self?.metrics }
        )
        manager.onSwitchModuleStep = { [weak state] delta in
            guard let state else { return }
            state.notchRouter.stepDestination(by: delta, preferences: state.preferences)
        }
        manager.onSwipeOpen = { [weak self, weak state] pointerX in
            self?.selectPreview(at: pointerX)
            state?.notchMachine.openFromGesture()
        }
        manager.onToggleNotch = { [weak state] in
            state?.notchMachine.toggleExpanded()
        }

        self.window = panel
        self.interactionManager = manager
        panel.orderFrontRegardless()

        bindState(state: state)
        installEnvironmentObservers()
    }

    private func selectPreview(at pointerX: CGFloat) {
        guard let state, let metrics,
              state.notchMachine.state == .compact || state.notchMachine.state == .liveActivity else { return }
        let bounds = metrics.hasPhysicalNotch
            ? metrics.notchRect
            : NSRect(x: metrics.centerX - 12, y: 0, width: 24, height: 0)
        if pointerX > bounds.maxX {
            state.notchRouter.select(.module(.energy))
        } else if pointerX < bounds.minX {
            if state.face.cameraRunning {
                state.notchRouter.select(.module(.face))
            } else if !state.media.sessions.isEmpty {
                state.notchRouter.select(.module(.media))
            }
        }
    }

    func toggle(state: NexusState) {
        if window == nil { start(state: state) }
        state.notchMachine.toggleExpanded()
    }

    func openModule(_ destination: NotchModuleDestination, fullWorkspace: Bool = false) {
        guard let state else { return }
        if window == nil { start(state: state) }
        state.notchRouter.select(destination)
        if fullWorkspace {
            state.notchMachine.expandFullWorkspace()
        } else {
            state.notchMachine.transition(to: .expanded)
        }
    }

    func refreshGeometry(animated: Bool = true) {
        guard let state, let panel = window, let screen = NotchGeometry.preferredScreen() else { return }
        let updated = NotchGeometry.metrics(for: screen)
        if metrics != updated { self.metrics = updated }

        let target = NotchGeometry.targetRect(
            for: state.notchMachine.state,
            metrics: updated,
            expandedSize: CGSize(width: state.preferences.expandedWidth, height: state.preferences.expandedHeight),
            destination: state.notchRouter.destination,
            virtualNotchEnabled: state.preferences.virtualNotchOnNonNotchDisplays
        )

        let needsKey = state.notchMachine.state.isOpen && (state.notchRouter.requiresKeyboardInput || state.notchMachine.isTextInputActive)
        panel.allowsKeyboardInput = needsKey

        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if panel.frame == target { return }

        if animated && !reduceMotion && state.preferences.animationSpeed > 0 {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = max(0.12, 0.24 / state.preferences.animationSpeed)
                ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                panel.animator().setFrame(target, display: true)
            }
        } else {
            panel.setFrame(target, display: true)
        }

        panel.orderFrontRegardless()
    }

    func focusForTextInput() {
        guard let panel = window else { return }
        panel.allowsKeyboardInput = true
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKey()
    }

    private func bindState(state: NexusState) {
        state.notchMachine.$state
            .receive(on: RunLoop.main)
            .sink { [weak self] visualState in
                guard let self else { return }
                self.interactionManager?.updateOutsideClickMonitor(isOpen: visualState.isOpen)
                self.refreshGeometry(animated: true)
            }
            .store(in: &cancellables)

        state.notchRouter.$destination
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.refreshGeometry(animated: true)
            }
            .store(in: &cancellables)

        state.preferences.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.refreshGeometry(animated: false)
                }
            }
            .store(in: &cancellables)
    }

    private func installEnvironmentObservers() {
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.refreshGeometry(animated: false) }
        }

        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.refreshGeometry(animated: false) }
        }

        workspaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.window?.orderFrontRegardless() }
        }
    }

    deinit {
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
        if let wakeObserver { NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver) }
        if let workspaceObserver { NSWorkspace.shared.notificationCenter.removeObserver(workspaceObserver) }
    }
}

struct IslandSettingsView: View {
    @EnvironmentObject var state: NexusState
    @ObservedObject var prefs: NotchPreferences
    @ObservedObject var machine: NotchStateMachine
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ModuleHeader(title: "Nexus Island", subtitle: "Hardware-anchored Dynamic Notch configuration.")
            if let m = state.island.metrics {
                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 6) {
                    GridRow { Text("Notch Mode"); Text(m.hasPhysicalNotch ? "Physical Display Notch" : "Virtual Notch").bold() }
                    GridRow { Text("Notch Frame"); Text("\(Int(m.notchRect.width)) × \(Int(m.notchRect.height)) pt").monospacedDigit() }
                    GridRow { Text("Display"); Text("\(Int(m.screenFrame.width)) × \(Int(m.screenFrame.height)) pt").monospacedDigit() }
                    GridRow { Text("Current State"); Text(machine.state.rawValue).foregroundStyle(NexusTheme.cyan) }
                }
                .font(.caption)
            }
            Toggle("Expand on hover", isOn: $prefs.hoverExpansionEnabled)
            Toggle("Pin expanded notch", isOn: $prefs.pinExpanded)
            Toggle("Virtual notch on non-notch displays", isOn: $prefs.virtualNotchOnNonNotchDisplays)
            HStack {
                Button("Compact") { machine.transition(to: .compact) }
                Button("Expanded") { machine.transition(to: .expanded) }
                Button("Full Workspace") { machine.expandFullWorkspace() }
                Button("Collapse") { machine.forceCollapse() }
            }
            .buttonStyle(.bordered)
            ModuleNote(text: "Swipe down on the compact notch to open. Swipe up on the panel header to close, or sideways to switch modules. Cmd+Shift+N toggles the notch.")
        }
    }
}

