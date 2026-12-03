import SwiftUI
import AppKit
<<<<<<< HEAD
=======
import Carbon.HIToolbox
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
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
<<<<<<< HEAD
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
=======
    var browserTarget: BrowserMediaTarget? = nil
    var reportedAt = Date()
    var shuffled: Bool? = nil
    var favorited: Bool? = nil
    var trackURI: String? = nil

    var canFavorite: Bool { favorited != nil || (app == "Spotify" && trackURI != nil) }

    var isPlaying: Bool { state == "playing" }
    var canSkip: Bool { !isBrowser && app != "QuickTime Player" }
}

@MainActor final class MediaStore: ObservableObject {
    @Published var selectedSessionID: String?
    @Published private(set) var sessions: [MediaSession] = []
    @Published private(set) var browserSessions: [MediaSession] = []
    @Published private(set) var nativeSessions: [MediaSession] = []
    @Published var status = ""
    @Published private(set) var actionStatus = ""
    @Published private(set) var nativeDiscoveryEnabled = UserDefaults.standard.bool(forKey: "nexus.media.nativeDiscovery")
    @Published var refreshing = false
    @Published private(set) var bridgeEnabled = UserDefaults.standard.bool(forKey: "nexus.media.bridgeEnabled")
    @Published var bridgeConnected = false
    @Published var bridgeStatus = ""
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
    @Published var bridgeExtensionID = UserDefaults.standard.string(forKey: "nexus.media.extensionId") ?? "" {
        didSet { UserDefaults.standard.set(bridgeExtensionID, forKey: "nexus.media.extensionId") }
    }

    private var pollTask: Task<Void, Never>?
    private var bridgeListener: BrowserSocketServer?
<<<<<<< HEAD

    private static let nativeApps: [(name: String, bundleId: String)] = [
        ("Spotify", "com.spotify.client"),
        ("Music", "com.apple.Music"),
=======
    private var bridgeGeneration: UUID?

    private static let nativeApps: [(name: String, bundleId: String)] = [
        ("Spotify", "com.spotify.client"),
        ("Apple Music", "com.apple.Music"),
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
        ("VLC", "org.videolan.vlc"),
        ("QuickTime Player", "com.apple.QuickTimePlayerX")
    ]

<<<<<<< HEAD
    init() {
        startBridgeServer()
    }

    func startBridgeServer() {
        guard bridgeListener == nil else { return }
        let server = BrowserSocketServer { [weak self] incoming in
            Task { @MainActor in
                guard let self else { return }
                self.bridgeConnected = true
=======
    static func bundleIdentifier(for session: MediaSession) -> String? {
        nativeApps.first { $0.name == session.app }?.bundleId
    }

    init() {
        if bridgeEnabled { startBridgeServer() }
    }

    func setBridgeEnabled(_ enabled: Bool) {
        guard enabled != bridgeEnabled else { return }
        bridgeEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "nexus.media.bridgeEnabled")
        if enabled {
            startBridgeServer()
        } else {
            bridgeListener?.stop()
            bridgeListener = nil
            bridgeGeneration = nil
            bridgeConnected = false
            browserSessions = []
            mergeSessions()
        }
    }

    private func startBridgeServer() {
        guard bridgeListener == nil else { return }
        let generation = UUID()
        bridgeGeneration = generation
        let server = BrowserSocketServer { [weak self] incoming, connected in
            Task { @MainActor in
                guard let self, self.bridgeGeneration == generation else { return }
                self.bridgeConnected = connected
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
                self.browserSessions = incoming
                self.mergeSessions()
            }
        }
        server.start()
        bridgeListener = server
    }

<<<<<<< HEAD
=======
    func enableNativeDiscovery() {
        nativeDiscoveryEnabled = true
        UserDefaults.standard.set(true, forKey: "nexus.media.nativeDiscovery")
        refresh()
    }

    func refreshWhileVisible() async {
        guard nativeDiscoveryEnabled else { return }
        while !Task.isCancelled {
            refresh()
            try? await Task.sleep(for: .seconds(3))
        }
    }

>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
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
<<<<<<< HEAD
        guard !refreshing else { return }
=======
        guard nativeDiscoveryEnabled, !refreshing else { return }
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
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
<<<<<<< HEAD
                        errors.append("\(entry.name): \(error.localizedDescription)")
=======
                        let denied = [-1743, -1744].contains((error as NSError).code)
                        errors.append(denied
                            ? "Allow Mac Nexus to control \(entry.name) in System Settings → Privacy & Security → Automation."
                            : "\(entry.name): \(error.localizedDescription)")
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
                    }
                }
                return (found, errors)
            }.value

            nativeSessions = result.0
            mergeSessions()
            if result.1.isEmpty {
<<<<<<< HEAD
                status = "\(sessions.count) active/running session(s)."
=======
                status = ""
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            } else {
                status = result.1.joined(separator: " · ")
            }
            refreshing = false
        }
    }

<<<<<<< HEAD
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
=======
    var selectedSession: MediaSession? {
        sessions.first { $0.id == selectedSessionID }
            ?? sessions.first(where: \.isPlaying)
            ?? sessions.first
    }

    private func mergeSessions() {
        let combined = nativeSessions + browserSessions
        let sorted = combined.filter(\.isPlaying) + combined.filter { !$0.isPlaying }
        if sessions != sorted { sessions = sorted }
    }

    func command(_ command: String, session: MediaSession, value: Double = 0) {
        guard value.isFinite else { return }
        if let target = session.browserTarget {
            bridgeListener?.sendCommand(action: command, target: target, value: value)
            return
        }
        guard Self.nativeApps.contains(where: { $0.name == session.app && !NSRunningApplication.runningApplications(withBundleIdentifier: $0.bundleId).isEmpty }) else { return }
        if command == "favorite", session.app == "Spotify" {
            toggleSpotifyFavorite(session)
            return
        }
        let app = session.app == "Apple Music" ? "Music" : session.app
        actionStatus = ""
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
        Task {
            let error = await Task.detached(priority: .utility) { () -> String? in
                do {
                    try Self.executeNativeCommand(command, app: app, value: value)
                    return nil
                } catch {
                    return error.localizedDescription
                }
            }.value
<<<<<<< HEAD
            if let error { status = error } else { refresh() }
=======
            if let error { actionStatus = error } else { refresh() }
        }
    }

    private func toggleSpotifyFavorite(_ session: MediaSession) {
        guard let trackURI = session.trackURI,
              let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.spotify.client").first else { return }
        guard CGPreflightPostEventAccess() else {
            actionStatus = "Allow Mac Nexus in Accessibility, then click the Spotify heart again."
            CGRequestPostEventAccess()
            return
        }

        actionStatus = ""
        Task {
            // Spotify handles this shortcut in its window. Verify the target and the track before sending it.
            app.activate()
            for _ in 0..<10 where !app.isActive {
                try? await Task.sleep(for: .milliseconds(40))
            }
            let currentURI = await Task.detached(priority: .userInitiated) {
                try? Self.queryNativePlayer(app: "Spotify")?.trackURI
            }.value
            guard app.isActive, currentURI == trackURI else {
                actionStatus = "Spotify lost focus or changed tracks. Try the heart again."
                return
            }
            guard let down = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(kVK_ANSI_B), keyDown: true),
                  let up = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(kVK_ANSI_B), keyDown: false) else { return }
            down.flags = [.maskAlternate, .maskShift]
            up.flags = down.flags
            down.postToPid(app.processIdentifier)
            up.postToPid(app.processIdentifier)
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
        }
    }

    func pauseAll() {
        for s in sessions where s.isPlaying {
            command("pause", session: s)
        }
<<<<<<< HEAD
        bridgeListener?.sendCommand(action: "pauseAll", tabId: 0, frameId: 0, value: 0)
=======
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
    }

    func installChromeNativeHostManifest() {
        let cleanID = bridgeExtensionID.trimmingCharacters(in: .whitespacesAndNewlines)
<<<<<<< HEAD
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
=======
        guard cleanID.utf8.count == 32, cleanID.utf8.allSatisfy({ (97...112).contains($0) }) else {
            bridgeStatus = "Enter the 32-letter ID from the Mac Nexus Chrome extension."
            return
        }
        guard let execPath = Bundle.main.executablePath else {
            bridgeStatus = "The Mac Nexus executable could not be located."
            return
        }
        let panel = NSOpenPanel()
        panel.message = "Choose Chrome’s NativeMessagingHosts folder, or its parent Chrome folder."
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        if let home = getpwuid(getuid())?.pointee.pw_dir {
            panel.directoryURL = URL(fileURLWithPath: String(cString: home))
                .appendingPathComponent("Library/Application Support/Google/Chrome", isDirectory: true)
        }
        panel.begin { [weak self] response in
            guard response == .OK, let selected = panel.url else { return }
            self?.writeChromeNativeHost(in: selected, extensionID: cleanID, executable: execPath)
        }
    }

    private func writeChromeNativeHost(in selected: URL, extensionID: String, executable: String) {
        let granted = selected.startAccessingSecurityScopedResource()
        defer { if granted { selected.stopAccessingSecurityScopedResource() } }
        let dir = selected.lastPathComponent == "NativeMessagingHosts" ? selected
            : selected.appendingPathComponent("NativeMessagingHosts", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let wrapperURL = dir.appendingPathComponent("macnexus-bridge.sh")
            let escapedPath = executable.replacingOccurrences(of: "'", with: "'\\''")
            let script = "#!/bin/sh\nexec '\(escapedPath)' --native-messaging-host\n"
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            try script.write(to: wrapperURL, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: wrapperURL.path)

            let manifest: [String: Any] = [
                "name": "com.macnexus.bridge",
                "description": "Mac Nexus MultiPlayer Bridge",
                "path": wrapperURL.path,
                "type": "stdio",
<<<<<<< HEAD
                "allowed_origins": ["chrome-extension://\(cleanID)/"]
            ]
            let data = try JSONSerialization.data(withJSONObject: manifest, options: [.prettyPrinted])
            try data.write(to: dir.appendingPathComponent("com.macnexus.bridge.json"))
            status = "Installed Chrome Native Messaging manifest for \(cleanID)."
        } catch {
            status = error.localizedDescription
=======
                "allowed_origins": ["chrome-extension://\(extensionID)/"]
            ]
            let data = try JSONSerialization.data(withJSONObject: manifest, options: [.prettyPrinted])
            try data.write(to: dir.appendingPathComponent("com.macnexus.bridge.json"))
            setBridgeEnabled(true)
            bridgeStatus = "Chrome host installed. Open the Mac Nexus extension and connect it."
        } catch {
            bridgeStatus = error.localizedDescription
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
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
<<<<<<< HEAD
                    return {p, name of current track, artist of current track, (duration of current track) / 1000.0, player position, v}
=======
                    set trackRef to current track
                    return {p, name of trackRef, artist of trackRef, (duration of trackRef) / 1000.0, player position, v, shuffling as text, spotify url of trackRef}
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
                on error
                    return {p, "No track", "", 0, 0, v}
                end try
            end tell
            """)
<<<<<<< HEAD
=======
            guard out.count >= 8, out[1] != "No track" else { return nil }
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            return MediaSession(
                id: "native:Spotify", app: "Spotify",
                title: out.count > 1 ? out[1] : "Unknown",
                artist: out.count > 2 ? out[2] : "",
                state: out.first ?? "stopped",
                duration: out.count > 3 ? Double(out[3]) : nil,
                position: out.count > 4 ? Double(out[4]) : nil,
                volume: out.count > 5 ? Double(out[5]) : nil,
<<<<<<< HEAD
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
=======
                isBrowser: false, canSeek: true, canVolume: true,
                shuffled: Bool(out[6]), trackURI: out[7].isEmpty ? nil : out[7]
            )
        case "Apple Music":
            let out = try ScriptRunner.run("""
            tell application id "com.apple.Music"
                set p to "stopped"
                if player state is playing then set p to "playing"
                if player state is paused then set p to "paused"
                set v to sound volume as number
                set trackName to ""
                set trackArtist to ""
                set trackDuration to 0
                set trackPosition to 0
                try
                    set trackName to name of current track
                end try
                try
                    set trackArtist to artist of current track
                end try
                try
                    set trackDuration to duration of current track
                end try
                try
                    set trackPosition to player position
                end try
                set favoriteLabel to ""
                try
                    set favoriteLabel to favorited of current track as text
                end try
                return {p, trackName, trackArtist, trackDuration, trackPosition, v, shuffle enabled as text, favoriteLabel}
            end tell
            """)
            guard out.count >= 8, !out[1].isEmpty || out[0] == "playing" else { return nil }
            return MediaSession(
                id: "native:Music", app: "Apple Music",
                title: out[1].isEmpty ? "Now playing" : out[1],
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
                artist: out.count > 2 ? out[2] : "",
                state: out.first ?? "stopped",
                duration: out.count > 3 ? Double(out[3]) : nil,
                position: out.count > 4 ? Double(out[4]) : nil,
                volume: out.count > 5 ? Double(out[5]) : nil,
<<<<<<< HEAD
                isBrowser: false, canSeek: true, canVolume: true, tabId: nil, frameId: nil
=======
                isBrowser: false, canSeek: true, canVolume: true,
                shuffled: Bool(out[6]), favorited: Bool(out[7])
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            )
        case "VLC":
            let out = try ScriptRunner.run("""
            tell application "VLC"
                set p to playing
                if p then
<<<<<<< HEAD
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
=======
                    set playbackLabel to "playing"
                else
                    set playbackLabel to "paused"
                end if
                try
                    return {playbackLabel, name of current item, "", duration of current item, current time, audio volume}
                on error
                    return {playbackLabel, "No media", "", 0, 0, 100}
                end try
            end tell
            """)
            guard out.count >= 6, out[1] != "No media" else { return nil }
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            return MediaSession(
                id: "native:VLC", app: "VLC",
                title: out.count > 1 ? out[1] : "Unknown",
                artist: "",
                state: out.first ?? "paused",
                duration: out.count > 3 ? Double(out[3]) : nil,
                position: out.count > 4 ? Double(out[4]) : nil,
                volume: out.count > 5 ? Double(out[5]).map { min(100, $0 / 2.56) } : nil,
<<<<<<< HEAD
                isBrowser: false, canSeek: true, canVolume: true, tabId: nil, frameId: nil
=======
                isBrowser: false, canSeek: true, canVolume: true
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            )
        case "QuickTime Player":
            let out = try ScriptRunner.run("""
            tell application "QuickTime Player"
                if (count of documents) is 0 then return {"stopped", "No document", "", 0, 0, 100}
                set d to front document
<<<<<<< HEAD
                set st to "paused"
                if playing of d then set st to "playing"
                return {st, name of d, "", duration of d, current time of d, (audio volume of d) * 100}
            end tell
            """)
=======
                set playbackLabel to "paused"
                if playing of d then set playbackLabel to "playing"
                return {playbackLabel, name of d, "", duration of d, current time of d, (audio volume of d) * 100}
            end tell
            """)
            guard out.count >= 6, out[1] != "No document" else { return nil }
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            return MediaSession(
                id: "native:QuickTime", app: "QuickTime Player",
                title: out.count > 1 ? out[1] : "Document",
                artist: "",
                state: out.first ?? "stopped",
                duration: out.count > 3 ? Double(out[3]) : nil,
                position: out.count > 4 ? Double(out[4]) : nil,
                volume: out.count > 5 ? Double(out[5]) : nil,
<<<<<<< HEAD
                isBrowser: false, canSeek: true, canVolume: true, tabId: nil, frameId: nil
=======
                isBrowser: false, canSeek: true, canVolume: true
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            )
        default:
            return nil
        }
    }

    private nonisolated static func executeNativeCommand(_ command: String, app: String, value: Double) throws {
        let clampedVol = Int(max(0, min(100, value)))
        let seekSec = max(0, value)
        switch (app, command) {
<<<<<<< HEAD
        case ("Spotify", "playpause"), ("Music", "playpause"):
            _ = try ScriptRunner.run("tell application \"\(app)\" to playpause")
        case ("Spotify", "pause"), ("Music", "pause"), ("VLC", "pause"):
=======
        case ("Spotify", "shuffle"):
            _ = try ScriptRunner.run("tell application \"Spotify\" to set shuffling to not shuffling")
        case ("Music", "shuffle"):
            _ = try ScriptRunner.run("tell application \"Music\" to set shuffle enabled to not shuffle enabled")
        case ("Music", "favorite"):
            _ = try ScriptRunner.run("""
            tell application id "com.apple.Music"
                set trackRef to current track
                set favorited of trackRef to not (favorited of trackRef)
            end tell
            """)
        case ("Spotify", "playpause"), ("Music", "playpause"):
            _ = try ScriptRunner.run("tell application \"\(app)\" to playpause")
        case ("Spotify", "pause"), ("Music", "pause"):
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            _ = try ScriptRunner.run("tell application \"\(app)\" to pause")
        case ("Spotify", "next track"), ("Music", "next track"):
            _ = try ScriptRunner.run("tell application \"\(app)\" to next track")
        case ("Spotify", "previous track"), ("Music", "previous track"):
            _ = try ScriptRunner.run("tell application \"\(app)\" to previous track")
        case ("Spotify", "volume"), ("Music", "volume"):
            _ = try ScriptRunner.run("tell application \"\(app)\" to set sound volume to \(clampedVol)")
        case ("Spotify", "seek"), ("Music", "seek"):
            _ = try ScriptRunner.run("tell application \"\(app)\" to set player position to \(seekSec)")
<<<<<<< HEAD
=======
        case ("VLC", "pause"):
            _ = try ScriptRunner.run("tell application \"VLC\" to if playing then play")
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
        case ("VLC", "playpause"):
            _ = try ScriptRunner.run("tell application \"VLC\" to play")
        case ("VLC", "next track"):
            _ = try ScriptRunner.run("tell application \"VLC\" to next")
        case ("VLC", "previous track"):
            _ = try ScriptRunner.run("tell application \"VLC\" to previous")
<<<<<<< HEAD
=======
        case ("VLC", "volume"):
            _ = try ScriptRunner.run("tell application \"VLC\" to set audio volume to \(Int((Double(clampedVol) * 2.56).rounded()))")
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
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
<<<<<<< HEAD
=======
        case ("QuickTime Player", "seek"):
            _ = try ScriptRunner.run("tell application \"QuickTime Player\" to if (count of documents) > 0 then set current time of front document to \(seekSec)")
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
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
<<<<<<< HEAD
                code: 1,
=======
                code: error?["NSAppleScriptErrorNumber"] as? Int ?? 1,
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
                userInfo: [NSLocalizedDescriptionKey: error?["NSAppleScriptErrorMessage"] as? String ?? "AppleScript failed or Automation permission was denied."]
            )
        }
        if result.numberOfItems == 0 { return [result.stringValue ?? ""] }
        return (1...result.numberOfItems).map { result.atIndex($0)?.stringValue ?? "" }
    }
}

<<<<<<< HEAD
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
=======
struct BrowserMediaTarget: Equatable {
    let connection: UUID
    let tab: Int
    let frame: Int
    let element: Int
}

final class BrowserSocketServer {
    // The sandbox container's Application Support path can exceed sockaddr_un.sun_path.
    static let socketPath = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        .appendingPathComponent("nexus-media.sock").path

    private let socketPath: String
    private let queue = DispatchQueue(label: "com.macnexus.media.bridge", qos: .utility)
    private let onSessions: ([MediaSession], Bool) -> Void
    private var listener: DispatchSourceRead?
    private var clients: [UUID: Int32] = [:]
    private var sessionsByClient: [UUID: [MediaSession]] = [:]

    init(socketPath: String = BrowserSocketServer.socketPath, onSessions: @escaping ([MediaSession], Bool) -> Void) {
        self.socketPath = socketPath
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
        self.onSessions = onSessions
    }

    func start() {
        queue.async { [weak self] in
<<<<<<< HEAD
            guard let self, !self.running else { return }
            unlink(Self.socketPath)
=======
            guard let self, self.listener == nil else { return }
            unlink(self.socketPath)
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            let fd = socket(AF_UNIX, SOCK_STREAM, 0)
            guard fd >= 0 else { return }
            var addr = sockaddr_un()
            addr.sun_family = sa_family_t(AF_UNIX)
<<<<<<< HEAD
            let bytes = Self.socketPath.utf8CString
=======
            let bytes = self.socketPath.utf8CString
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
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
<<<<<<< HEAD
            chmod(Self.socketPath, 0o600)
            self.serverFD = fd
            self.running = true

            while self.running {
                let client = accept(fd, nil, nil)
                if client < 0 { break }
                self.clientFDs.append(client)
                DispatchQueue.global(qos: .utility).async {
                    self.readLoop(clientFD: client)
=======
            chmod(self.socketPath, 0o600)
            guard fcntl(fd, F_SETFL, O_NONBLOCK) != -1 else { close(fd); return }
            let listener = DispatchSource.makeReadSource(fileDescriptor: fd, queue: self.queue)
            listener.setEventHandler { [weak self] in self?.acceptClient(listenerFD: fd) }
            listener.setCancelHandler { close(fd) }
            self.listener = listener
            listener.resume()
        }
    }

    func stop() {
        queue.sync {
            self.listener?.cancel()
            self.listener = nil
            unlink(self.socketPath)
            for client in self.clients.values {
                shutdown(client, SHUT_RDWR)
            }
        }
    }

    private func acceptClient(listenerFD: Int32) {
        guard listener != nil else { return }
        let client = accept(listenerFD, nil, nil)
        guard client >= 0 else { return }
        var peerUID: uid_t = 0
        var peerGID: gid_t = 0
        guard getpeereid(client, &peerUID, &peerGID) == 0, peerUID == geteuid(),
              fcntl(client, F_SETFL, 0) != -1 else {
            close(client)
            return
        }
        var noSignal: Int32 = 1
        setsockopt(client, SOL_SOCKET, SO_NOSIGPIPE, &noSignal, socklen_t(MemoryLayout<Int32>.size))
        var timeout = timeval(tv_sec: 1, tv_usec: 0)
        setsockopt(client, SOL_SOCKET, SO_SNDTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size))
        let connection = UUID()
        clients[connection] = client
        DispatchQueue.global(qos: .utility).async {
            self.readLoop(clientFD: client, connection: connection)
        }
    }

    func sendCommand(action: String, target: BrowserMediaTarget, value: Double) {
        guard ["playpause", "pause", "volume", "seek"].contains(action) else { return }
        let mappedAction = action == "playpause" ? "toggle" : action
        let payload: [String: Any] = [
            "v": 1, "action": mappedAction, "tabId": target.tab, "frameId": target.frame,
            "index": target.element, "value": value
        ]
        guard var data = try? JSONSerialization.data(withJSONObject: payload) else { return }
        data.append(0x0A)
        let bytes = data
        queue.async { [weak self] in
            guard let fd = self?.clients[target.connection] else { return }
            bytes.withUnsafeBytes { buffer in
                guard let start = buffer.baseAddress else { return }
                var offset = 0
                while offset < buffer.count {
                    let written = write(fd, start.advanced(by: offset), buffer.count - offset)
                    guard written > 0 else { shutdown(fd, SHUT_RDWR); return }
                    offset += written
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
                }
            }
        }
    }

<<<<<<< HEAD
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
=======
    private func readLoop(clientFD: Int32, connection: UUID) {
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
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
<<<<<<< HEAD
                handleMessage(lineData)
            }
        }
        close(clientFD)
        queue.async { [weak self] in
            self?.clientFDs.removeAll { $0 == clientFD }
        }
    }

    private func handleMessage(_ data: Data) {
=======
                queue.async { self.handleMessage(lineData, connection: connection) }
            }
        }
        queue.async {
            self.clients.removeValue(forKey: connection)
            self.sessionsByClient.removeValue(forKey: connection)
            close(clientFD)
            self.publishSessions()
        }
    }

    private func publishSessions() {
        onSessions(sessionsByClient.values.flatMap { $0 }.sorted { $0.id < $1.id }, !sessionsByClient.isEmpty)
    }

    private func handleMessage(_ data: Data, connection: UUID) {
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              (obj["v"] as? Int) == 1,
              (obj["type"] as? String) == "sessions",
              let rawList = obj["sessions"] as? [[String: Any]] else { return }
        let mapped: [MediaSession] = rawList.prefix(20).compactMap { item in
            guard let tabId = item["tabId"] as? Int,
                  let frameId = item["frameId"] as? Int,
                  let title = item["title"] as? String else { return nil }
<<<<<<< HEAD
=======
            let element = item["index"] as? Int ?? 0
            guard element >= 0 else { return nil }
            let target = BrowserMediaTarget(connection: connection, tab: tabId, frame: frameId, element: element)
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            let playing = item["playing"] as? Bool ?? false
            let vol = (item["volume"] as? Double).map { $0 * 100.0 }
            let pos = item["position"] as? Double
            let dur = item["duration"] as? Double
            let host = item["origin"] as? String ?? "Browser"
            return MediaSession(
<<<<<<< HEAD
                id: "browser:\(tabId):\(frameId)",
=======
                id: "browser:\(connection):\(tabId):\(frameId):\(element)",
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
                app: "Browser (\(host))",
                title: String(title.prefix(120)),
                artist: host,
                state: playing ? "playing" : "paused",
                duration: dur,
                position: pos,
                volume: vol,
                isBrowser: true,
<<<<<<< HEAD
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
=======
                canSeek: (dur ?? 0) > 0,
                canVolume: true,
                browserTarget: target
            )
        }
        sessionsByClient[connection] = mapped
        publishSessions()
    }

    deinit { listener?.cancel() }
}

enum BrowserBridgeHost {
    private static func readExactly(_ count: Int) -> Data? {
        var data = Data()
        while data.count < count {
            let part = FileHandle.standardInput.readData(ofLength: count - data.count)
            guard !part.isEmpty else { return nil }
            data.append(part)
        }
        return data
    }

>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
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
<<<<<<< HEAD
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
=======
                guard ok == 0 else { close(fd); exit(1) }
                var noSignal: Int32 = 1
                setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &noSignal, socklen_t(MemoryLayout<Int32>.size))
                DispatchQueue.global(qos: .utility).async {
                    var sockBuf = Data()
                    var tmp = [UInt8](repeating: 0, count: 4096)
                    while true {
                        let n = read(fd, &tmp, tmp.count)
                        if n <= 0 { exit(0) }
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
            } else {
                close(fd)
                exit(1)
            }
            while true {
                guard let lenData = readExactly(4) else { break }
                let length = lenData.withUnsafeBytes { $0.loadUnaligned(as: UInt32.self).littleEndian }
                if length == 0 || length > 65536 { break }
                guard var body = readExactly(Int(length)) else { break }
                body.append(0x0A)
                let sent = body.withUnsafeBytes { buffer in
                    guard let start = buffer.baseAddress else { return false }
                    var offset = 0
                    while offset < buffer.count {
                        let written = write(fd, start.advanced(by: offset), buffer.count - offset)
                        guard written > 0 else { return false }
                        offset += written
                    }
                    return true
                }
                guard sent else { break }
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            }
            close(fd)
        }
        exit(0)
    }
}

struct MediaView: View {
    @ObservedObject var store: MediaStore
    var compact = false
<<<<<<< HEAD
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

=======

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !compact { ModuleHeader(title: "Nexus Media", subtitle: "Control native players and connected Chrome tabs.") }
            HStack {
                if store.nativeDiscoveryEnabled {
                    Button("Refresh") { store.refresh() }.disabled(store.refreshing)
                } else {
                    Button("Connect Players") { store.enableNativeDiscovery() }
                }
                Button("Pause All") { store.pauseAll() }.disabled(store.sessions.allSatisfy { !$0.isPlaying })
                Spacer()
                Text(store.refreshing ? "Syncing…" : "\(store.sessions.count) sessions")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if store.sessions.isEmpty {
                Text(store.nativeDiscoveryEnabled
                     ? "Waiting for playback in Apple Music, Spotify, VLC, QuickTime or connected Chrome tabs."
                     : "Connect to discover playback in Apple Music, Spotify, VLC and QuickTime.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if store.sessions.count > 1 {
                Picker("Now playing controls", selection: Binding(
                    get: { store.selectedSession?.id },
                    set: { store.selectedSessionID = $0 }
                )) {
                    ForEach(store.sessions) { session in
                        Text("\(session.app) · \(session.title)").tag(Optional(session.id))
                    }
                }
            }
            ForEach(store.sessions) { session in
                MediaSessionCard(store: store, session: session)
            }
            if compact {
                DisclosureGroup(store.bridgeConnected ? "Chrome Connected" : "Connect Chrome") {
                    TextField("Chrome extension ID", text: $store.bridgeExtensionID)
                    Button("Install Chrome Host…") { store.installChromeNativeHostManifest() }
                    if !store.bridgeStatus.isEmpty { ModuleNote(text: store.bridgeStatus) }
                }
            }
            if !store.status.isEmpty { ModuleNote(text: store.status) }
            if !store.actionStatus.isEmpty { ModuleNote(text: store.actionStatus) }
        }
        .task(id: store.nativeDiscoveryEnabled) { await store.refreshWhileVisible() }
    }
}

struct MediaSessionCard: View {
    let store: MediaStore
    let session: MediaSession

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(session.app) · \(session.state.capitalized)")
                .font(.caption)
                .foregroundStyle(session.isPlaying ? NexusTheme.mint : .secondary)
                .lineLimit(1)
            Text(session.title).font(.subheadline.bold()).lineLimit(1)
            if !session.artist.isEmpty {
                Text(session.artist).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            HStack(spacing: 8) {
                if session.canSkip { control("previous track", icon: "backward.fill", label: "Previous track") }
                control("playpause", icon: session.isPlaying ? "pause.fill" : "play.fill",
                        label: session.isPlaying ? "Pause" : "Play")
                if session.canSkip { control("next track", icon: "forward.fill", label: "Next track") }
                if session.canSeek, let pos = session.position, let duration = session.duration, duration > 0 {
                    control("seek", icon: "gobackward.10", label: "Back 10 seconds", value: max(0, pos - 10))
                    control("seek", icon: "goforward.10", label: "Forward 10 seconds", value: min(duration, pos + 10))
                }
                Spacer(minLength: 0)
                if session.canVolume, let volume = session.volume {
                    MediaVolumeControl(volume: volume) { store.command("volume", session: session, value: $0) }
                        .frame(maxWidth: 100)
                }
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
    }

    private func control(_ command: String, icon: String, label: String, value: Double = 0) -> some View {
        Button { store.command(command, session: session, value: value) } label: { Image(systemName: icon) }
            .accessibilityLabel(label)
            .help(label)
    }
}

private struct MediaVolumeControl: View {
    let volume: Double
    let commit: (Double) -> Void
    @State private var draft: Double?
    @State private var pending: Double?
    @State private var editing = false

    var body: some View {
        Slider(value: Binding(get: { draft ?? pending ?? volume }, set: { value in
            if editing { draft = value } else { submit(value) }
        }), in: 0...100) { isEditing in
            editing = isEditing
            guard !isEditing, let draft else { return }
            submit(draft)
            self.draft = nil
        }
        .onChange(of: volume) { _, reported in
            if let pending, abs(pending - reported) <= 1 { self.pending = nil }
        }
        .task(id: pending) {
            guard pending != nil else { return }
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled { pending = nil }
        }
        .accessibilityLabel("Volume")
    }

    private func submit(_ value: Double) {
        pending = value
        commit(value)
    }
}
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
