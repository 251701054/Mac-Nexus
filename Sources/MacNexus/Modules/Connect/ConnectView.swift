import SwiftUI
import AppKit
struct ConnectView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ModuleHeader(title: "Nexus Connect", subtitle: "Apple ecosystem only.")
            Link("Apple Support: Continuity", destination: URL(string: "https://support.apple.com/en-us/102418")!)
            Button("Open AirDrop in Finder") { NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app/Contents/Applications/AirDrop.app")) }
            ModuleNote(text: "Use Nexus Shelf for native sharing. Device discovery, AirPods battery and iPhone integration are planned, not implemented.")
        }
    }
}
