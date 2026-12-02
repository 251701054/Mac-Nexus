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
        guard let target, !target.isTerminated, let screen = NSScreen.main else { status = "No target app or screen."; return }
        let app = AXUIElementCreateApplication(target.processIdentifier)
        var ref: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXFocusedWindowAttribute as CFString, &ref) == .success, let ref, CFGetTypeID(ref) == AXUIElementGetTypeID() else { status = "No accessible focused window."; return }
        let window = unsafeBitCast(ref, to: AXUIElement.self)
        let visible = screen.visibleFrame; let primaryTop = NSScreen.screens.first?.frame.maxY ?? screen.frame.maxY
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
            ModuleHeader(title: "Nexus Space", subtitle: "Tile the most recently active non-Nexus app.")
            Button("Request Accessibility") { store.requestAccess() }
            HStack { Button("Tile left") { store.tile(left: true) }; Button("Tile right") { store.tile(left: false) } }
            Text(store.status).foregroundStyle(.secondary)
            ModuleNote(text: "Starter targets the main display and accessible windows only; multi-monitor layouts and global shortcuts are pending.")
        }
    }
}
