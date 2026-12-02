import SwiftUI
import AppKit
import QuickLookUI

enum ShelfBucket: String, CaseIterable, Identifiable, Codable {
    case main = "Shelf"
    case pinned = "Pinned"
    case priv = "Private"
    var id: String { rawValue }
}

struct ShelfItem: Identifiable, Codable, Equatable {
    var id = UUID()
    let url: URL
    var bookmarkData: Data?
    var bucket: ShelfBucket = .main
    var addedAt: Date = Date()

    var name: String { url.lastPathComponent.isEmpty ? url.absoluteString : url.lastPathComponent }

    var resolvedURL: URL {
        if let bookmarkData {
            var stale = false
            if let resolved = try? URL(
                resolvingBookmarkData: bookmarkData,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &stale
            ) {
                return resolved
            }
        }
        return url
    }

    var isMissing: Bool {
        let u = resolvedURL
        return u.isFileURL && !FileManager.default.fileExists(atPath: u.path)
    }
}

@MainActor final class ShelfStore: ObservableObject {
    @Published private(set) var items: [ShelfItem] = []
    @Published var activeBucket: ShelfBucket = .main
    @Published var status = ""
    @Published var isSharingPickerOpen = false

    private let key = "nexus.shelf.references.v2"
    private let legacyKey = "nexus.shelf.references.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([ShelfItem].self, from: data) {
            items = decoded
        } else if let data = UserDefaults.standard.data(forKey: legacyKey),
                  let decoded = try? JSONDecoder().decode([ShelfItem].self, from: data) {
            items = decoded
            persist()
        }
    }

    func items(in bucket: ShelfBucket) -> [ShelfItem] {
        items.filter { $0.bucket == bucket }
    }

    func add(_ urls: [URL], to bucket: ShelfBucket? = nil) {
        let target = bucket ?? activeBucket
        for url in urls where !items.contains(where: { $0.url == url && $0.bucket == target }) {
            let bookmark = try? url.bookmarkData(
                options: [.withSecurityScope],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            items.append(ShelfItem(url: url, bookmarkData: bookmark, bucket: target))
        }
        persist()
    }

    func remove(_ id: UUID) {
        items.removeAll { $0.id == id }
        persist()
    }

    func move(_ id: UUID, to bucket: ShelfBucket) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        items[idx].bucket = bucket
        persist()
    }

    func clear(bucket: ShelfBucket? = nil) {
        if let bucket {
            items.removeAll { $0.bucket == bucket }
        } else {
            items = []
        }
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func chooseFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        if panel.runModal() == .OK { add(panel.urls) }
    }

    func validURLs(_ ids: Set<UUID>) -> [URL] {
        items
            .filter { ids.contains($0.id) && !$0.isMissing }
            .map(\.resolvedURL)
    }

    func airDrop(_ ids: Set<UUID>) {
        performSharing(ids, named: .sendViaAirDrop, label: "AirDrop")
    }

    func shareViaMessages(_ ids: Set<UUID>) {
        performSharing(ids, named: .composeMessage, label: "Messages")
    }

    func shareViaMail(_ ids: Set<UUID>) {
        performSharing(ids, named: .composeEmail, label: "Mail")
    }

    private func performSharing(_ ids: Set<UUID>, named name: NSSharingService.Name, label: String) {
        let urls = validURLs(ids)
        guard !urls.isEmpty,
              let service = NSSharingService(named: name),
              service.canPerform(withItems: urls) else {
            status = "\(label) is unavailable or selected files are missing."
            return
        }
        service.perform(withItems: urls)
        status = "Opened native \(label). Completion is managed by macOS."
    }

    func compressToZip(_ ids: Set<UUID>) {
        let urls = validURLs(ids)
        guard !urls.isEmpty else {
            status = "Select at least one existing file to compress."
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = urls.count == 1 ? "\(urls[0].deletingPathExtension().lastPathComponent).zip" : "MacNexusArchive.zip"
        guard panel.runModal() == .OK, let dest = panel.url else { return }

        Task {
            let err = await Task.detached(priority: .utility) { () -> String? in
                do {
                    let staging = FileManager.default.temporaryDirectory.appendingPathComponent("nexus-zip-\(UUID().uuidString)", isDirectory: true)
                    try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
                    defer { try? FileManager.default.removeItem(at: staging) }
                    for u in urls {
                        try FileManager.default.copyItem(at: u, to: staging.appendingPathComponent(u.lastPathComponent))
                    }
                    let proc = Process()
                    proc.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
                    proc.arguments = ["-c", "-k", "--sequesterRsrc", staging.path, dest.path]
                    try proc.run()
                    proc.waitUntilExit()
                    return proc.terminationStatus == 0 ? nil : "ditto exited with status \(proc.terminationStatus)."
                } catch {
                    return error.localizedDescription
                }
            }.value
            if let err {
                status = err
            } else {
                add([dest])
                status = "Created \(dest.lastPathComponent) and added to Shelf."
            }
        }
    }

    func quickLook(_ url: URL) {
        ShelfQuickLookCoordinator.shared.preview(url: url)
    }

    func buildAISummaryPrompt(for ids: Set<UUID>) -> String? {
        let urls = validURLs(ids)
        guard !urls.isEmpty else { return nil }
        var sections: [String] = ["Analyze these selected files (metadata and safe text excerpts):"]
        for u in urls.prefix(5) {
            let attrs = (try? FileManager.default.attributesOfItem(atPath: u.path)) ?? [:]
            let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
            var snippet = "(binary or non-UTF8 file)"
            if let data = try? Data(contentsOf: u, options: .mappedIfSafe), data.count <= 262_144,
               let text = String(data: data, encoding: .utf8) {
                snippet = String(text.prefix(1500))
            }
            sections.append("- File: \(u.lastPathComponent) (\(size) bytes)\n  Excerpt:\n\(snippet)")
        }
        return sections.joined(separator: "\n")
    }
}

@MainActor final class ShelfQuickLookCoordinator: NSObject, QLPreviewPanelDataSource {
    static let shared = ShelfQuickLookCoordinator()
    private var previewURL: URL?

    func preview(url: URL) {
        previewURL = url
        guard let panel = QLPreviewPanel.shared() else { return }
        panel.dataSource = self
        panel.reloadData()
        panel.makeKeyAndOrderFront(nil)
    }

    nonisolated func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int { 1 }
    nonisolated func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> QLPreviewItem! {
        MainActor.assumeIsolated { previewURL as NSURL? }
    }
}

struct SharePicker: NSViewRepresentable {
    let urls: [URL]
    var onOpenChanged: ((Bool) -> Void)?

    func makeNSView(context: Context) -> NSButton {
        NSButton(title: "Share…", target: context.coordinator, action: #selector(Coordinator.share(_:)))
    }

    func updateNSView(_ view: NSButton, context: Context) {
        context.coordinator.urls = urls
        context.coordinator.onOpenChanged = onOpenChanged
        view.isEnabled = !urls.isEmpty
    }

    func makeCoordinator() -> Coordinator { Coordinator(urls: urls, onOpenChanged: onOpenChanged) }

    final class Coordinator: NSObject, NSSharingServicePickerDelegate {
        var urls: [URL]
        var onOpenChanged: ((Bool) -> Void)?
        private var picker: NSSharingServicePicker?

        init(urls: [URL], onOpenChanged: ((Bool) -> Void)?) {
            self.urls = urls
            self.onOpenChanged = onOpenChanged
        }

        @objc func share(_ sender: NSButton) {
            onOpenChanged?(true)
            let p = NSSharingServicePicker(items: urls)
            p.delegate = self
            picker = p
            p.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
        }

        func sharingServicePicker(_ sharingServicePicker: NSSharingServicePicker, didChoose service: NSSharingService?) {
            onOpenChanged?(false)
        }
    }
}

struct ShelfView: View {
    @ObservedObject var store: ShelfStore
    var compact = false
    @State private var selected = Set<UUID>()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !compact {
                ModuleHeader(title: "Nexus Shelf", subtitle: "Hold references, drag out, compress, and share through macOS.")
            }
            Picker("Shelf", selection: $store.activeBucket) {
                ForEach(ShelfBucket.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            VStack(spacing: 4) {
                Image(systemName: "tray.and.arrow.down").font(.title3).foregroundStyle(NexusTheme.violet)
                Text("Drop files, folders, images, or URLs here").font(.caption)
            }
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
            .dropDestination(for: URL.self) { urls, _ in
                store.add(urls)
                return !urls.isEmpty
            }

            let bucketItems = store.items(in: store.activeBucket)
            HStack(spacing: 6) {
                Button("Add…") { store.chooseFiles() }
                Button("Select all") { selected = Set(bucketItems.map(\.id)) }
                Button("ZIP") { store.compressToZip(selected) }.disabled(selected.isEmpty)
                Spacer()
                Text("\(bucketItems.count) items").font(.caption).foregroundStyle(.secondary)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(bucketItems) { item in
                        HStack {
                            Toggle(isOn: Binding(
                                get: { selected.contains(item.id) },
                                set: { if $0 { selected.insert(item.id) } else { selected.remove(item.id) } }
                            )) {
                                HStack(spacing: 4) {
                                    Text(item.name).lineLimit(1)
                                    if item.isMissing {
                                        Text("Missing").font(.caption2).foregroundStyle(NexusTheme.alertRed)
                                    }
                                }
                            }
                            .toggleStyle(.checkbox)
                            Spacer()
                            Button { store.quickLook(item.resolvedURL) } label: { Image(systemName: "eye") }.help("Quick Look")
                            Button { NSWorkspace.shared.open(item.resolvedURL) } label: { Image(systemName: "arrow.up.right.square") }.help("Open")
                            Button {
                                selected.remove(item.id)
                                store.remove(item.id)
                            } label: { Image(systemName: "xmark") }.help("Remove reference only")
                        }
                        .padding(4)
                        .draggable(item.resolvedURL)
                    }
                }
            }
            .frame(minHeight: 55, maxHeight: compact ? 110 : 210)

            HStack(spacing: 6) {
                Button("AirDrop") { store.airDrop(selected) }.disabled(selected.isEmpty)
                Button("Messages") { store.shareViaMessages(selected) }.disabled(selected.isEmpty)
                Button("Mail") { store.shareViaMail(selected) }.disabled(selected.isEmpty)
                SharePicker(urls: store.validURLs(selected)) { open in
                    store.isSharingPickerOpen = open
                }
                .frame(width: 82, height: 24)
            }
            if !store.status.isEmpty { Text(store.status).font(.caption).foregroundStyle(.secondary) }
        }
    }
}

