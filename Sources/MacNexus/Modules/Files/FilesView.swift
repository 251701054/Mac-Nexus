import SwiftUI
import AppKit

@MainActor final class FilesStore: ObservableObject {
    @Published var directory: URL?
    @Published var files: [URL] = []
    @Published var search = ""
    @Published var status = "Choose a folder."

    var filteredFiles: [URL] {
        files.filter { search.isEmpty || $0.lastPathComponent.localizedCaseInsensitiveContains(search) }
    }

    func choose() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            files = try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
            directory = url
            status = "\(files.count) items"
        } catch {
            directory = nil
            files = []
            status = error.localizedDescription
        }
    }
}

struct FilesView: View {
    @ObservedObject var store: FilesStore
    @ObservedObject var shelf: ShelfStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(store.directory?.lastPathComponent ?? "Folder browser", systemImage: "folder.fill").font(.headline)
            HStack {
                Button("Choose folder…") { store.choose() }
                if store.directory != nil { TextField("Find a file", text: $store.search) }
            }
            Text(store.directory?.path ?? store.status).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            if store.directory == nil {
                ContentUnavailableView("Choose a folder to browse", systemImage: "folder.badge.plus")
            } else if store.filteredFiles.isEmpty {
                Text(store.search.isEmpty ? "This folder is empty." : "No matching files.").foregroundStyle(.secondary)
            } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(store.filteredFiles, id: \.self) { url in
                        HStack {
                            Text(url.lastPathComponent).lineLimit(1)
                            Spacer()
                            Button("Open") { NSWorkspace.shared.open(url) }
                            Button("To Shelf") { shelf.add([url]) }
                        }
                        .font(.caption)
                        .padding(.vertical, 2)
                    }
                }
            }
            .frame(maxHeight: 200)
            }
        }
    }
}

