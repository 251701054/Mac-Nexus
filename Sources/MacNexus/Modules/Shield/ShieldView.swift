import SwiftUI
struct ShieldView: View {
    @ObservedObject var face: FaceStore
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ModuleHeader(title: "Nexus Shield", subtitle: "Privacy-first camera status and future presence policies.")
            Label(face.cameraRunning ? "Nexus camera active" : "Nexus camera inactive", systemImage: face.cameraRunning ? "video.fill" : "video.slash")
            Button("Stop Nexus camera") { face.stop() }.disabled(!face.cameraRunning || face.busy)
            Button("Clear experimental face reference") { face.clearEnrollment() }.disabled(face.busy)
            ModuleNote(text: "Only Nexus camera activity is shown. Continuous presence detection, walk-away lock and shoulder-surfing protection are not implemented. Apple Passwords and passkeys remain entirely under macOS control.")
        }
    }
}
