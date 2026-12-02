import SwiftUI
import AppKit
import Carbon

@MainActor final class NotchInteractionManager {
    private weak var stateMachine: NotchStateMachine?
    private weak var window: NotchWindow?
    private var metricsProvider: () -> PhysicalNotchMetrics?

    private var dragMonitor: Any?
    private var dragUpMonitor: Any?
    private var outsideClickMonitor: Any?
    private var localKeyMonitor: Any?
    private var localScrollMonitor: Any?
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private var gestureDelta = CGPoint.zero
    private var gestureHandled = false

    var onSwitchModuleStep: ((Int) -> Void)?
    var onToggleNotch: (() -> Void)?
    var onSwipeOpen: ((CGFloat) -> Void)?

    init(
        stateMachine: NotchStateMachine,
        window: NotchWindow,
        metricsProvider: @escaping () -> PhysicalNotchMetrics?
    ) {
        self.stateMachine = stateMachine
        self.window = window
        self.metricsProvider = metricsProvider
        installDragMonitors()
        installLocalMonitors()
        registerGlobalHotKey()
    }

    deinit {
        if let dragMonitor { NSEvent.removeMonitor(dragMonitor) }
        if let dragUpMonitor { NSEvent.removeMonitor(dragUpMonitor) }
        if let outsideClickMonitor { NSEvent.removeMonitor(outsideClickMonitor) }
        if let localKeyMonitor { NSEvent.removeMonitor(localKeyMonitor) }
        if let localScrollMonitor { NSEvent.removeMonitor(localScrollMonitor) }
        if let hotKeyRef { UnregisterEventHotKey(hotKeyRef) }
        if let eventHandlerRef { RemoveEventHandler(eventHandlerRef) }
    }

    func updateOutsideClickMonitor(isOpen: Bool) {
        if isOpen && outsideClickMonitor == nil {
            outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
                Task { @MainActor in
                    guard let self, let sm = self.stateMachine, let win = self.window else { return }
                    guard sm.state.isOpen, sm.canAutoCollapse else { return }
                    let loc = NSEvent.mouseLocation
                    if !win.frame.insetBy(dx: -8, dy: -8).contains(loc) {
                        sm.forceCollapse()
                    }
                }
            }
        } else if !isOpen, let monitor = outsideClickMonitor {
            NSEvent.removeMonitor(monitor)
            outsideClickMonitor = nil
        }
    }

    private func installDragMonitors() {
        dragMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDragged]) { [weak self] _ in
            Task { @MainActor in
                guard let self, let sm = self.stateMachine, let metrics = self.metricsProvider() else { return }
                let triggerRect = metrics.notchRect.insetBy(dx: -54, dy: -26)
                let mouse = NSEvent.mouseLocation
                if triggerRect.contains(mouse) {
                    let pb = NSPasteboard(name: .drag)
                    let hasPayload = (pb.types?.isEmpty == false)
                    if hasPayload && sm.state != .dragAndDrop {
                        sm.beginDragAndDrop()
                    }
                }
            }
        }

        dragUpMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseUp]) { [weak self] _ in
            Task { @MainActor in
                guard let self, let sm = self.stateMachine else { return }
                if sm.state == .dragAndDrop {
                    try? await Task.sleep(nanoseconds: 250_000_000)
                    if sm.isDragging {
                        sm.endDragAndDrop()
                    }
                }
            }
        }
    }

    private func installLocalMonitors() {
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53, let sm = self?.stateMachine, sm.state.isOpen {
                sm.forceCollapse()
                return nil
            }
            return event
        }

        localScrollMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            self?.handleScroll(event) == true ? nil : event
        }
    }

    private func handleScroll(_ event: NSEvent) -> Bool {
        guard let machine = stateMachine, let window, event.window === window,
              event.hasPreciseScrollingDeltas, !event.phase.isEmpty, event.momentumPhase.isEmpty else { return false }

        if event.phase.contains(.began) {
            gestureDelta = .zero
            gestureHandled = false
        }
        guard !gestureHandled else { return true }

        let isClosed = machine.state.isCollapsedOrCompact
        let isExpanded = machine.state == .expanded || machine.state == .fullWorkspace
        let headerHeight = (metricsProvider()?.hasPhysicalNotch == true
            ? metricsProvider()?.notchRect.height ?? 28 : 12) + 34
        let inHeader = event.locationInWindow.y >= window.frame.height - headerHeight
        guard isClosed || (isExpanded && inHeader) else { return false }

        gestureDelta.x += event.scrollingDeltaX
        gestureDelta.y += event.isDirectionInvertedFromDevice ? event.scrollingDeltaY : -event.scrollingDeltaY
        let horizontal = abs(gestureDelta.x) > abs(gestureDelta.y) * 1.5
        let vertical = abs(gestureDelta.y) > abs(gestureDelta.x) * 1.5

        if isClosed && vertical && gestureDelta.y > 24 {
            onSwipeOpen?(window.frame.minX + event.locationInWindow.x)
        } else if isExpanded && vertical && gestureDelta.y < -24 && machine.canAutoCollapse {
            machine.forceCollapse()
        } else if isExpanded && horizontal && abs(gestureDelta.x) > 28 {
            onSwitchModuleStep?(gestureDelta.x < 0 ? 1 : -1)
        } else {
            return false
        }
        gestureHandled = true
        return true
    }

    private func registerGlobalHotKey() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, userData in
                guard let userData else { return noErr }
                let manager = Unmanaged<NotchInteractionManager>.fromOpaque(userData).takeUnretainedValue()
                Task { @MainActor in
                    manager.onToggleNotch?()
                }
                return noErr
            },
            1,
            &eventType,
            selfPtr,
            &eventHandlerRef
        )

        // Cmd + Shift + N
        let hotKeyID = EventHotKeyID(signature: 0x4D4E_5831, id: 1) // 'MNX1'
        RegisterEventHotKey(
            UInt32(kVK_ANSI_N),
            UInt32(cmdKey | shiftKey),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }
}

final class NotchHostingView<Content: View>: NSHostingView<Content> {
    var onHoverChanged: ((Bool) -> Void)?
    private var trackingArea: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea {
            removeTrackingArea(trackingArea)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        onHoverChanged?(true)
    }

    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        onHoverChanged?(false)
    }
}
