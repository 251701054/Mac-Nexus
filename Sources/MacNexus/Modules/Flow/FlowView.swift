import SwiftUI

struct FlowView: View {
    @EnvironmentObject var state: NexusState
    var openShelf: (() -> Void)? = nil
    @State private var feedback = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Quick actions", systemImage: "bolt.fill").font(.headline)
            HStack(spacing: 8) {
                tile("Open shelf", "tray") { if let openShelf { openShelf() } else { state.selection = .shelf } }
                tile("Refresh", "arrow.clockwise") { state.system.refresh(); state.media.refresh(); feedback = "System refreshed. Checking media sessions…" }
                tile("Eco mode", "leaf") { state.profile = .eco; feedback = "Eco profile enabled." }
            }
            if !feedback.isEmpty { Text(feedback).font(.caption).foregroundStyle(.secondary) }
        }
    }
    private func tile(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon).foregroundStyle(.mint)
                Text(title).font(.callout.weight(.medium))
            }.frame(maxWidth: .infinity, alignment: .leading).padding(12)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
        }.buttonStyle(.plain)
    }
}
