import SwiftUI
import AppKit
import Darwin

struct MediaSession: Identifiable, Equatable {
    let id: String
    let app: String
    let title: String
    let artist: String
    let state: String
    let duration: Double?
    let position: Double?
    let volume: Double?
    let isBrowser: Bool
    let canSeek: Bool
    let canVolume: Bool
    let tabId: Int?
    let frameId: Int?

    var isPlaying: Bool {
        state.lowercased().contains("play")
    }
}

@MainActor final class MediaStore: ObservableObject {
    @Published private(set) var sessions: [MediaSession] = []
    @Published private(set) var browserSessions: [MediaSession] = []
    @Published private(set) var nativeSessions: [MediaSession] = []
    @Published var status = "Refresh or enable background sync to discover media."
    @Published var refreshing = false
    @Published var bridgeConnected = false
    @Published var bridgeExtensionID = UserDefaults.standard.string(forKey: "nexus.media.extensionId") ?? "" {
        didSet { UserDefaults.standard.set(bridgeExtensionID, forKey: "nexus.media.extensionId") }
    }

    private var pollTask: Task<Void, Never>?
    private var bridgeListener: BrowserSocketServer?

    private static let nativeApps: [(name: String, bundleId: String)] = [
        ("Spotify", "com.spotify.client"),
        ("Music", "com.apple.Music"),
        ("VLC", "org.videolan.vlc"),
        ("QuickTime Player", "com.apple.QuickTimePlayerX")
    ]

    init() {
        startBridgeServer()
    }

    func startBridgeServer() {
        guard bridgeListener == nil else { return }
        let server = BrowserSocketServer { [weak self] incoming in
            Task { @MainActor in
                guard let self else { return }
                self.bridgeConnected = true
                self.browserSessions = incoming
                self.mergeSessions()
            }
        }
        server.start()
        bridgeListener = server
    }

    func setBackgroundPolling(enabled: Bool, interval: Double) {
        pollTask?.cancel()
        pollTask = nil
        guard enabled else { return }
        let clamped = max(2.0, interval)
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                self?.refresh()
                try? await Task.sleep(nanoseconds: UInt64(clamped * 1_000_000_000))
            }
        }
    }

    func refresh() {
        guard !refreshing else { return }
        refreshing = true
        let running = Self.nativeApps.filter { !NSRunningApplication.runningApplications(withBundleIdentifier: $0.bundleId).isEmpty }

        Task {
            let result = await Task.detached(priority: .utility) { () -> ([MediaSession], [String]) in
                var found: [MediaSession] = []
                var errors: [String] = []
                for entry in running {
                    do {
                        if let session = try Self.queryNativePlayer(app: entry.name) {
                            found.append(session)
                        }
                    } catch {
                        errors.append("\(entry.name): \(error.localizedDescription)")
                    }
                }
                return (found, errors)
            }.value

            nativeSessions = result.0
            mergeSessions()
            if result.1.isEmpty {
                status = "\(sessions.count) active/running session(s)."
            } else {
                status = result.1.joined(separator: " · ")
            }
            refreshing = false
        }
    }

    private func mergeSessions() {
        sessions = nativeSessions + browserSessions
    }

    func command(_ command: String, session: MediaSession, value: Double = 0) {
        if session.isBrowser, let tabId = session.tabId, let frameId = session.frameId {
            bridgeListener?.sendCommand(action: command, tabId: tabId, frameId: frameId, value: value)
            return
        }
        guard Self.nativeApps.contains(where: { $0.name == session.app && !NSRunningApplication.runningApplications(withBundleIdentifier: $0.bundleId).isEmpty }) else { return }
        let app = session.app
        Task {
            let error = await Task.detached(priority: .utility) { () -> String? in
                do {
                    try Self.executeNativeCommand(command, app: app, value: value)
                    return nil
                } catch {
                    return error.localizedDescription
                }
            }.value
            if let error { status = error } else { refresh() }
        }
    }

    func pauseAll() {
        for s in sessions where s.isPlaying {
            command("pause", session: s)
        }
        bridgeListener?.sendCommand(action: "pauseAll", tabId: 0, frameId: 0, value: 0)
    }

    func installChromeNativeHostManifest() {
        let cleanID = bridgeExtensionID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanID.isEmpty, cleanID.allSatisfy({ $0.isLetter && $0.isLowercase }) else {
            status = "Enter a valid lowercase Chromium extension ID first."
            return
        }
        guard let execPath = Bundle.main.executablePath else {
            status = "Cannot determine executable path."
            return
        }
        let dir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Google/Chrome/NativeMessagingHosts", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let wrapperURL = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support/MacNexus/macnexus-bridge.sh")
            try FileManager.default.createDirectory(at: wrapperURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let script = "#!/bin/sh\nexec \"\(execPath)\" --native-messaging-host\n"
            try script.write(to: wrapperURL, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: wrapperURL.path)

            let manifest: [String: Any] = [
                "name": "com.macnexus.bridge",
                "description": "Mac Nexus MultiPlayer Bridge",
                "path": wrapperURL.path,
                "type": "stdio",
                "allowed_origins": ["chrome-extension://\(cleanID)/"]
            ]
            let data = try JSONSerialization.data(withJSONObject: manifest, options: [.prettyPrinted])
            try data.write(to: dir.appendingPathComponent("com.macnexus.bridge.json"))
            status = "Installed Chrome Native Messaging manifest for \(cleanID)."
        } catch {
            status = error.localizedDescription
        }
    }

    private nonisolated static func queryNativePlayer(app: String) throws -> MediaSession? {
        switch app {
        case "Spotify":
            let out = try ScriptRunner.run("""
            tell application "Spotify"
                set p to player state as text
                set v to sound volume as number
                try
                    return {p, name of current track, artist of current track, (duration of current track) / 1000.0, player position, v}
                on error
                    return {p, "No track", "", 0, 0, v}
                end try
            end tell
            """)
            return MediaSession(
                id: "native:Spotify", app: "Spotify",
                title: out.count > 1 ? out[1] : "Unknown",
                artist: out.count > 2 ? out[2] : "",
                state: out.first ?? "stopped",
                duration: out.count > 3 ? Double(out[3]) : nil,
                position: out.count > 4 ? Double(out[4]) : nil,
                volume: out.count > 5 ? Double(out[5]) : nil,
                isBrowser: false, canSeek: true, canVolume: true, tabId: nil, frameId: nil
            )
        case "Music":
            let out = try ScriptRunner.run("""
            tell application "Music"
                set p to player state as text
                set v to sound volume as number
                try
                    return {p, name of current track, artist of current track, duration of current track, player position, v}
                on error
                    return {p, "No track", "", 0, 0, v}
                end try
            end tell
            """)
            return MediaSession(
                id: "native:Music", app: "Music",
                title: out.count > 1 ? out[1] : "Unknown",
                artist: out.count > 2 ? out[2] : "",
                state: out.first ?? "stopped",
                duration: out.count > 3 ? Double(out[3]) : nil,
                position: out.count > 4 ? Double(out[4]) : nil,
                volume: out.count > 5 ? Double(out[5]) : nil,
                isBrowser: false, canSeek: true, canVolume: true, tabId: nil, frameId: nil
            )
        case "VLC":
            let out = try ScriptRunner.run("""
            tell application "VLC"
                set p to playing
                if p then
                    set st to "playing"
                else
                    set st to "paused"
                end if
                try
                    return {st, name of current item, "", duration of current item, current time, audio volume}
                on error
                    return {st, "No media", "", 0, 0, 100}
                end try
            end tell
            """)
            return MediaSession(
                id: "native:VLC", app: "VLC",
                title: out.count > 1 ? out[1] : "Unknown",
                artist: "",
                state: out.first ?? "paused",
                duration: out.count > 3 ? Double(out[3]) : nil,
                position: out.count > 4 ? Double(out[4]) : nil,
                volume: out.count > 5 ? Double(out[5]).map { min(100, $0 / 2.56) } : nil,
                isBrowser: false, canSeek: true, canVolume: true, tabId: nil, frameId: nil
            )
        case "QuickTime Player":
            let out = try ScriptRunner.run("""
            tell application "QuickTime Player"
                if (count of documents) is 0 then return {"stopped", "No document", "", 0, 0, 100}
                set d to front document
                set st to "paused"
                if playing of d then set st to "playing"
                return {st, name of d, "", duration of d, current time of d, (audio volume of d) * 100}
            end tell
            """)
            return MediaSession(
                id: "native:QuickTime", app: "QuickTime Player",
                title: out.count > 1 ? out[1] : "Document",
                artist: "",
                state: out.first ?? "stopped",
                duration: out.count > 3 ? Double(out[3]) : nil,
                position: out.count > 4 ? Double(out[4]) : nil,
                volume: out.count > 5 ? Double(out[5]) : nil,
                isBrowser: false, canSeek: true, canVolume: true, tabId: nil, frameId: nil
            )
        default:
            return nil
        }
    }

    private nonisolated static func executeNativeCommand(_ command: String, app: String, value: Double) throws {
        let clampedVol = Int(max(0, min(100, value)))
        let seekSec = max(0, value)
        switch (app, command) {
        case ("Spotify", "playpause"), ("Music", "playpause"):
            _ = try ScriptRunner.run("tell application \"\(app)\" to playpause")
        case ("Spotify", "pause"), ("Music", "pause"), ("VLC", "pause"):
            _ = try ScriptRunner.run("tell application \"\(app)\" to pause")
        case ("Spotify", "next track"), ("Music", "next track"):
            _ = try ScriptRunner.run("tell application \"\(app)\" to next track")
        case ("Spotify", "previous track"), ("Music", "previous track"):
            _ = try ScriptRunner.run("tell application \"\(app)\" to previous track")
        case ("Spotify", "volume"), ("Music", "volume"):
            _ = try ScriptRunner.run("tell application \"\(app)\" to set sound volume to \(clampedVol)")
        case ("Spotify", "seek"), ("Music", "seek"):
            _ = try ScriptRunner.run("tell application \"\(app)\" to set player position to \(seekSec)")
        case ("VLC", "playpause"):
            _ = try ScriptRunner.run("tell application \"VLC\" to play")
        case ("VLC", "next track"):
            _ = try ScriptRunner.run("tell application \"VLC\" to next")
        case ("VLC", "previous track"):
            _ = try ScriptRunner.run("tell application \"VLC\" to previous")
        case ("VLC", "seek"):
            _ = try ScriptRunner.run("tell application \"VLC\" to set current time to \(Int(seekSec))")
        case ("QuickTime Player", "playpause"):
            _ = try ScriptRunner.run("""
            tell application "QuickTime Player"
                if (count of documents) > 0 then
                    if playing of front document then
                        pause front document
                    else
                        play front document
                    end if
                end if
            end tell
            """)
        case ("QuickTime Player", "pause"):
            _ = try ScriptRunner.run("tell application \"QuickTime Player\" to if (count of documents) > 0 then pause front document")
        case ("QuickTime Player", "volume"):
            let ratio = max(0.0, min(1.0, value / 100.0))
            _ = try ScriptRunner.run("tell application \"QuickTime Player\" to if (count of documents) > 0 then set audio volume of front document to \(ratio)")
        default:
            break
        }
    }
}

// Fixed scripts only. No user text is interpolated into executable AppleScript.
enum ScriptRunner {
    static func run(_ source: String) throws -> [String] {
        var error: NSDictionary?
        let script = NSAppleScript(source: source)
        guard let result = script?.executeAndReturnError(&error), error == nil else {
            throw NSError(
                domain: "NexusMedia",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: error?["NSAppleScriptErrorMessage"] as? String ?? "AppleScript failed or Automation permission was denied."]
            )
        }
        if result.numberOfItems == 0 { return [result.stringValue ?? ""] }
        return (1...result.numberOfItems).map { result.atIndex($0)?.stringValue ?? "" }
    }
}

final class BrowserSocketServer {
    static let socketPath: String = {
        let dir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/MacNexus", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("media-bridge.sock").path
    }()

    private let queue = DispatchQueue(label: "com.macnexus.media.bridge", qos: .utility)
    private let onSessions: ([MediaSession]) -> Void
    private var serverFD: Int32 = -1
    private var clientFDs: [Int32] = []
    private var running = false

    init(onSessions: @escaping ([MediaSession]) -> Void) {
        self.onSessions = onSessions
    }

    func start() {
        queue.async { [weak self] in
            guard let self, !self.running else { return }
            unlink(Self.socketPath)
            let fd = socket(AF_UNIX, SOCK_STREAM, 0)
            guard fd >= 0 else { return }
            var addr = sockaddr_un()
            addr.sun_family = sa_family_t(AF_UNIX)
            let bytes = Self.socketPath.utf8CString
            guard bytes.count < MemoryLayout.size(ofValue: addr.sun_path) else {
                close(fd)
                return
            }
            withUnsafeMutableBytes(of: &addr.sun_path) { buf in
                bytes.withUnsafeBytes { src in
                    buf.copyMemory(from: src)
                }
            }
            let len = socklen_t(MemoryLayout<sockaddr_un>.size)
            let bound = withUnsafePointer(to: &addr) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    bind(fd, $0, len)
                }
            }
            guard bound == 0, listen(fd, 4) == 0 else {
                close(fd)
                return
            }
            chmod(Self.socketPath, 0o600)
            self.serverFD = fd
            self.running = true

            while self.running {
                let client = accept(fd, nil, nil)
                if client < 0 { break }
                self.clientFDs.append(client)
                DispatchQueue.global(qos: .utility).async {
                    self.readLoop(clientFD: client)
                }
            }
        }
    }

    func sendCommand(action: String, tabId: Int, frameId: Int, value: Double) {
        guard ["playpause", "toggle", "pause", "volume", "pauseAll"].contains(action) else { return }
        let mappedAction = action == "playpause" ? "toggle" : action
        let payload: [String: Any] = ["v": 1, "action": mappedAction, "tabId": tabId, "frameId": frameId, "value": value]
        guard let data = try? JSONSerialization.data(withJSONObject: payload), var line = String(data: data, encoding: .utf8) else { return }
        line.append("\n")
        let bytes = Array(line.utf8)
        queue.async { [weak self] in
            guard let self else { return }
            for fd in self.clientFDs {
                _ = bytes.withUnsafeBytes { write(fd, $0.baseAddress, bytes.count) }
            }
        }
    }

    private func readLoop(clientFD: Int32) {
        var buffer = Data()
        var chunk = [UInt8](repeating: 0, count: 4096)
        while true {
            let n = read(clientFD, &chunk, chunk.count)
            if n <= 0 { break }
            buffer.append(contentsOf: chunk[0..<n])
            if buffer.count > 65536 { break }
            while let nl = buffer.firstIndex(of: 0x0A) {
                let lineData = buffer.subdata(in: 0..<nl)
                buffer.removeSubrange(0...nl)
                handleMessage(lineData)
            }
        }
        close(clientFD)
        queue.async { [weak self] in
            self?.clientFDs.removeAll { $0 == clientFD }
        }
    }

    private func handleMessage(_ data: Data) {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              (obj["v"] as? Int) == 1,
              (obj["type"] as? String) == "sessions",
              let rawList = obj["sessions"] as? [[String: Any]] else { return }
        let mapped: [MediaSession] = rawList.prefix(20).compactMap { item in
            guard let tabId = item["tabId"] as? Int,
                  let frameId = item["frameId"] as? Int,
                  let title = item["title"] as? String else { return nil }
            let playing = item["playing"] as? Bool ?? false
            let vol = (item["volume"] as? Double).map { $0 * 100.0 }
            let pos = item["position"] as? Double
            let dur = item["duration"] as? Double
            let host = item["origin"] as? String ?? "Browser"
            return MediaSession(
                id: "browser:\(tabId):\(frameId)",
                app: "Browser (\(host))",
                title: String(title.prefix(120)),
                artist: host,
                state: playing ? "playing" : "paused",
                duration: dur,
                position: pos,
                volume: vol,
                isBrowser: true,
                canSeek: false,
                canVolume: true,
                tabId: tabId,
                frameId: frameId
            )
        }
        onSessions(mapped)
    }

    deinit {
        running = false
        if serverFD >= 0 { close(serverFD) }
    }
}

enum BrowserBridgeHost {
    static func runStdioBridgeAndExit() -> Never {
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        if fd >= 0 {
            var addr = sockaddr_un()
            addr.sun_family = sa_family_t(AF_UNIX)
            let bytes = BrowserSocketServer.socketPath.utf8CString
            if bytes.count < MemoryLayout.size(ofValue: addr.sun_path) {
                withUnsafeMutableBytes(of: &addr.sun_path) { buf in
                    bytes.withUnsafeBytes { src in buf.copyMemory(from: src) }
                }
                let ok = withUnsafePointer(to: &addr) {
                    $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                        connect(fd, $0, socklen_t(MemoryLayout<sockaddr_un>.size))
                    }
                }
                if ok == 0 {
                    DispatchQueue.global(qos: .utility).async {
                        var sockBuf = Data()
                        var tmp = [UInt8](repeating: 0, count: 4096)
                        while true {
                            let n = read(fd, &tmp, tmp.count)
                            if n <= 0 { break }
                            sockBuf.append(contentsOf: tmp[0..<n])
                            while let nl = sockBuf.firstIndex(of: 0x0A) {
                                let msg = sockBuf.subdata(in: 0..<nl)
                                sockBuf.removeSubrange(0...nl)
                                var lenLE = UInt32(msg.count).littleEndian
                                let header = Data(bytes: &lenLE, count: 4)
                                FileHandle.standardOutput.write(header)
                                FileHandle.standardOutput.write(msg)
                            }
                        }
                    }
                }
            }
            while true {
                let lenData = FileHandle.standardInput.readData(ofLength: 4)
                if lenData.count < 4 { break }
                let length = lenData.withUnsafeBytes { $0.load(as: UInt32.self).littleEndian }
                if length == 0 || length > 65536 { break }
                var body = FileHandle.standardInput.readData(ofLength: Int(length))
                body.append(0x0A)
                _ = body.withUnsafeBytes { write(fd, $0.baseAddress, body.count) }
            }
            close(fd)
        }
        exit(0)
    }
}

struct MediaView: View {
    @ObservedObject var store: MediaStore
    var compact = false
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !compact { ModuleHeader(title: "Nexus Media", subtitle: "Control multiple native players and bridged browser tabs.") }
            HStack {
                Button("Refresh") { store.refresh() }.disabled(store.refreshing)
                Button("Pause All") { store.pauseAll() }.disabled(store.sessions.allSatisfy { !$0.isPlaying })
                Spacer()
                Text(store.refreshing ? "Syncing…" : "\(store.sessions.count) sessions").font(.caption).foregroundStyle(.secondary)
            }
            if store.sessions.isEmpty {
                Text("No running supported players detected (Spotify, Music, VLC, QuickTime, or bridged Chromium extension).")
                    .font(.caption).foregroundStyle(.secondary)
            }
            ForEach(store.sessions) { s in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("\(s.app) · \(s.state)").font(.caption).foregroundStyle(s.isPlaying ? NexusTheme.mint : .secondary)
                        Spacer()
                        if let pos = s.position, let dur = s.duration, dur > 0 {
                            Text("\(Int(pos))s / \(Int(dur))s").font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }
                    Text(s.title).font(.subheadline.bold()).lineLimit(1)
                    if !s.artist.isEmpty { Text(s.artist).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
                    HStack(spacing: 8) {
                        if !s.isBrowser {
                            Button { store.command("previous track", session: s) } label: { Image(systemName: "backward.fill") }
                                .accessibilityLabel("Previous track")
                        }
                        Button { store.command("playpause", session: s) } label: {
                            Image(systemName: s.isPlaying ? "pause.fill" : "play.fill")
                        }
                        .accessibilityLabel(s.isPlaying ? "Pause" : "Play")
                        if !s.isBrowser {
                            Button { store.command("next track", session: s) } label: { Image(systemName: "forward.fill") }
                                .accessibilityLabel("Next track")
                        }
                        if s.canVolume, let vol = s.volume {
                            Slider(value: Binding(
                                get: { vol },
                                set: { store.command("volume", session: s, value: $0) }
                            ), in: 0...100)
                            .frame(maxWidth: 120)
                        }
                    }
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
            }
            if !compact {
                ModuleNote(text: store.status)
            }
        }
    }
}

