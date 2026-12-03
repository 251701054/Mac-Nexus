import SwiftUI
import AppKit
import ApplicationServices

@MainActor final class WindowStore: ObservableObject {
    @Published var status = "Choose another app's window, then return to Nexus."
    private var target: NSRunningApplication?
    private var observer: NSObjectProtocol?
    init() {
        if let app = NSWorkspace.shared.frontmostApplication, app.processIdentifier != ProcessInfo.processInfo.processIdentifier { target = app }
        observer = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication, app.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return }
            Task { @MainActor in self?.target = app }
        }
    }
    func requestAccess() { let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary; status = AXIsProcessTrustedWithOptions(options) ? "Accessibility authorized." : "Enable Accessibility in System Settings." }
    func tile(left: Bool) {
        guard AXIsProcessTrusted() else { status = "Accessibility permission required."; return }
        guard let target, !target.isTerminated, let primary = NSScreen.screens.first else { status = "No target app or screen."; return }
        let app = AXUIElementCreateApplication(target.processIdentifier)
        var ref: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXFocusedWindowAttribute as CFString, &ref) == .success, let ref, CFGetTypeID(ref) == AXUIElementGetTypeID() else { status = "No accessible focused window."; return }
        let window = unsafeBitCast(ref, to: AXUIElement.self)
        let primaryTop = primary.frame.maxY
        var positionRef: CFTypeRef?
        var sizeRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &positionRef) == .success,
              AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeRef) == .success,
              let positionRef, let sizeRef,
              CFGetTypeID(positionRef) == AXValueGetTypeID(),
              CFGetTypeID(sizeRef) == AXValueGetTypeID() else {
            status = "Could not determine the window’s display."
            return
        }
        var windowOrigin = CGPoint.zero
        var windowSize = CGSize.zero
        guard AXValueGetValue(unsafeBitCast(positionRef, to: AXValue.self), .cgPoint, &windowOrigin),
              AXValueGetValue(unsafeBitCast(sizeRef, to: AXValue.self), .cgSize, &windowSize) else {
            status = "Could not determine the window’s bounds."
            return
        }
        let frame = CGRect(x: windowOrigin.x, y: primaryTop - windowOrigin.y - windowSize.height,
                           width: windowSize.width, height: windowSize.height)
        let screen = NSScreen.screens.filter { frame.intersects($0.frame) }.max {
            let first = frame.intersection($0.frame)
            let second = frame.intersection($1.frame)
            return first.width * first.height < second.width * second.height
        } ?? primary
        let visible = screen.visibleFrame
        var point = CGPoint(x: visible.minX + (left ? 0 : visible.width / 2), y: primaryTop - visible.maxY)
        var size = CGSize(width: visible.width / 2, height: visible.height)
        guard let p = AXValueCreate(.cgPoint, &point), let s = AXValueCreate(.cgSize, &size) else { return }
        let a = AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, s); let b = AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, p)
        status = a == .success && b == .success ? "Requested tiling for \(target.localizedName ?? "app")." : "Window rejected size or position."
    }
}
struct WindowView: View {
    @ObservedObject var store: WindowStore
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Window Tiling", systemImage: "macwindow")
                    .font(.headline)
                Spacer()
                if !AXIsProcessTrusted() {
                    Button("Allow Accessibility…") { store.requestAccess() }
                }
            }
            HStack(spacing: 8) {
                tileButton("Tile Left", left: true)
                tileButton("Tile Right", left: false)
            }
            Label(store.status, systemImage: "info.circle")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }

    private func tileButton(_ title: String, left: Bool) -> some View {
        Button {
            store.tile(left: left)
        } label: {
            VStack(spacing: 6) {
                Image(systemName: left ? "rectangle.lefthalf.filled" : "rectangle.righthalf.filled")
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(NexusTheme.cyan)
                Text(title).font(.callout.weight(.medium))
            }
            .frame(maxWidth: .infinity, minHeight: 74)
            .contentShape(Rectangle())
        }
        .buttonStyle(.bordered)
    }
}
