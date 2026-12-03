import SwiftUI
import AppKit

@MainActor final class FilesStore: ObservableObject {
    @Published var directory: URL?
    @Published var files: [URL] = []
    @Published var search = ""
    @Published var status = "Choose a folder."
    @Published private(set) var loading = false
    private var requestID = UUID()

    var filteredFiles: [URL] {
        files.filter { search.isEmpty || $0.lastPathComponent.localizedCaseInsensitiveContains(search) }
    }

    func choose() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let request = UUID()
        requestID = request
        loading = true
        directory = nil
        files = []
        status = "Reading folder…"
        Task {
            let result = await Task.detached(priority: .userInitiated) {
                Result {
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    return try FileManager.default.contentsOfDirectory(
                        at: url, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]
                    ).sorted { $0.lastPathComponent < $1.lastPathComponent }
                }
            }.value
            guard request == requestID else { return }
            loading = false
            switch result {
            case .success(let contents):
                directory = url
                files = contents
                status = "\(contents.count) items"
            case .failure(let error):
                status = error.localizedDescription
            }
        }
    }
}

struct FilesView: View {
    @ObservedObject var store: FilesStore
    @ObservedObject var shelf: ShelfStore
    var addToShelf: ((URL) -> Bool)?
    @State private var shelfError = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if store.loading {
                ProgressView("Reading folder…")
                    .frame(maxWidth: .infinity, minHeight: 132)
            } else if let directory = store.directory {
                HStack {
                    Label(directory.lastPathComponent, systemImage: "folder.fill")
                        .font(.headline)
                        .lineLimit(1)
                        .help(directory.path)
                    Spacer()
                    Button("Change Folder…") { store.choose() }
                }
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Filter files", text: $store.search)
                        .textFieldStyle(.plain)
                    if !store.search.isEmpty {
                        Button("Clear filter", systemImage: "xmark.circle.fill") { store.search = "" }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.plain)
                    }
                }
                .padding(8)
                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 8))

                if shelfError {
                    Label("Could not add this item to Shelf.", systemImage: "exclamationmark.circle")
                        .font(.callout)
                        .foregroundStyle(.orange)
                }
                if store.filteredFiles.isEmpty {
                    Text(store.search.isEmpty ? "This folder is empty." : "No matching files.")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 64)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 4) {
                            ForEach(store.filteredFiles, id: \.self) { url in
                                HStack(spacing: 10) {
                                    Label(url.lastPathComponent, systemImage: "doc")
                                        .lineLimit(1)
                                    Spacer()
                                    Button("Open") { withFolderAccess { NSWorkspace.shared.open(url) } }
                                    Button("To Shelf") {
                                        if let addToShelf {
                                            shelfError = !withFolderAccess { addToShelf(url) }
                                        } else {
                                            withFolderAccess { shelf.add([url]) }
                                        }
                                    }
                                }
                                .padding(7)
                                .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 8))
                            }
                        }
                    }
                    .frame(height: min(180, CGFloat(store.filteredFiles.count) * 38))
                }
            } else {
                ContentUnavailableView {
                    Label("Browse files", systemImage: "folder")
                } description: {
                    Text(store.status == "Choose a folder." ? "Open files or add them to Shelf." : store.status)
                } actions: {
                    Button("Choose Folder…") { store.choose() }
                        .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, minHeight: 148)
            }
        }
        .onChange(of: store.directory) { _, _ in shelfError = false }
    }

    private func withFolderAccess<T>(_ action: () -> T) -> T {
        let folder = store.directory
        let access = folder?.startAccessingSecurityScopedResource() ?? false
        defer { if access { folder?.stopAccessingSecurityScopedResource() } }
        return action()
    }
}

