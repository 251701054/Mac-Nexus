import SwiftUI

@MainActor final class TerminalStore: ObservableObject {
    @Published var output = "Choose a read-only diagnostic command."
    @Published var busy = false
    private var activeProcess: Process?

    func run(_ path: String, _ args: [String]) {
        guard !busy else { return }
        busy = true
        let store = self
        Task {
            let result = await Task.detached(priority: .utility) { () -> String in
                let process = Process()
                let pipe = Pipe()
                process.executableURL = URL(fileURLWithPath: path)
                process.arguments = args
                process.standardOutput = pipe
                process.standardError = pipe
                await MainActor.run { store.activeProcess = process }
                do {
                    try process.run()
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    process.waitUntilExit()
                    return String(decoding: data, as: UTF8.self) + "\nExit: \(process.terminationStatus)"
                } catch {
                    return error.localizedDescription
                }
            }.value
            activeProcess = nil
            output = result
            busy = false
        }
    }

    func cancel() {
        activeProcess?.terminate()
        activeProcess = nil
        busy = false
    }
}

struct TerminalView: View {
    @ObservedObject var store: TerminalStore
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ModuleHeader(title: "Nexus Terminal", subtitle: "Read-only diagnostics without arbitrary shell execution.")
            HStack {
                Button("macOS version") { store.run("/usr/bin/sw_vers", []) }
                Button("Disk usage") { store.run("/bin/df", ["-h", "/"]) }
                Button("Architecture") { store.run("/usr/bin/uname", ["-m"]) }
                if store.busy {
                    Button("Stop") { store.cancel() }
                }
            }
            .disabled(store.busy)
            ScrollView {
                Text(store.output)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
            }
            .frame(maxHeight: 160)
            .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
            ModuleNote(text: "Only fixed read-only executables are allowed.")
        }
    }
}

