import SwiftUI
import AppKit

final class NexusAppDelegate: NSObject, NSApplicationDelegate {
    weak var state: NexusState?

    func applicationDidFinishLaunching(_ notification: Notification) {
        enforceSingleInstance()
        Task { @MainActor in
            state?.startUtilityLifecycle()
            if let arg = CommandLine.arguments.first(where: { $0.hasPrefix("--notch-state=") }) {
                let value = String(arg.dropFirst("--notch-state=".count))
                switch value {
                case "compact": state?.notchMachine.transition(to: .compact)
                case "expanded": state?.notchMachine.transition(to: .expanded)
                case "fullWorkspace": state?.notchMachine.expandFullWorkspace()
                default: state?.notchMachine.forceCollapse()
                }
            }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    private func enforceSingleInstance() {
        guard let bundleID = Bundle.main.bundleIdentifier else { return }
        let currentPID = ProcessInfo.processInfo.processIdentifier
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .filter { $0.processIdentifier != currentPID }
        if !others.isEmpty {
            NSApp.terminate(nil)
        }
    }
}

@main struct MacNexusApp: App {
    @NSApplicationDelegateAdaptor(NexusAppDelegate.self) private var appDelegate
    @StateObject private var state = NexusState()

    init() {
        if CommandLine.arguments.contains("--native-messaging-host") {
            BrowserBridgeHost.runStdioBridgeAndExit()
        }
    }

    var body: some Scene {
        MenuBarExtra(
            "Mac Nexus",
            systemImage: "circle.hexagongrid.fill",
            isInserted: Binding(
                get: { state.preferences.showMenuBarIcon },
                set: { state.preferences.showMenuBarIcon = $0 }
            )
        ) {
            MenuControls()
                .environmentObject(state)
                .onAppear {
                    appDelegate.state = state
                    state.startUtilityLifecycle()
                }
        }

        Settings {
            DashboardView(prefs: state.preferences, media: state.media)
                .environmentObject(state)
                .frame(minWidth: 780, minHeight: 520)
                .preferredColorScheme(.dark)
                .onAppear { appDelegate.state = state }
        }
    }
}

struct MenuControls: View {
    @EnvironmentObject var state: NexusState

    var body: some View {
        Button("Toggle Notch (Cmd+Shift+N)") { state.island.toggle(state: state) }
        Button("Expand Full Workspace") {
            state.island.start(state: state)
            state.notchMachine.expandFullWorkspace()
        }
        Button("Compact / Live View") {
            state.island.start(state: state)
            state.notchMachine.transition(to: .compact)
        }
        Button("Collapse Notch") { state.notchMachine.forceCollapse() }
        Divider()
        Button("Refresh Media") { state.media.refresh() }
        SettingsLink {
            Text("Settings…")
        }
        Divider()
        Button("Quit Mac Nexus") { NSApp.terminate(nil) }
    }
}

