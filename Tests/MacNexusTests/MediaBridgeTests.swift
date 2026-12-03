import Darwin
import Foundation
import XCTest
@testable import MacNexus

final class MediaBridgeTests: XCTestCase {
    func testCommandsRouteToTheSelectedBrowserConnectionAndElement() throws {
        let path = "/tmp/nexus-\(UUID().uuidString).sock"
        defer { unlink(path) }
        let sent = expectation(description: "command delivered")
        let disconnected = expectation(description: "sessions removed on disconnect")
        let first = socket(AF_UNIX, SOCK_STREAM, 0)
        let second = socket(AF_UNIX, SOCK_STREAM, 0)
        defer { close(first); close(second) }
        let server = BrowserSocketServer(socketPath: path) { sessions, connected in
            if let selected = sessions.first(where: { $0.title == "Second audio" }),
               let target = selected.browserTarget, sessions.count == 3 {
                XCTAssertEqual(Set(sessions.map(\.id)).count, 3)
                self.sendPause(to: target)
                sent.fulfill()
            }
            if !connected { disconnected.fulfill() }
        }
        self.server = server
        server.start()

        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        withUnsafeMutableBytes(of: &address.sun_path) { destination in
            path.utf8CString.withUnsafeBytes { destination.copyMemory(from: $0) }
        }
        func connectClient(_ fd: Int32) -> Bool {
            withUnsafePointer(to: &address) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    connect(fd, $0, socklen_t(MemoryLayout<sockaddr_un>.size)) == 0
                }
            }
        }
        let deadline = Date().addingTimeInterval(2)
        var connected = false
        while Date() < deadline {
            if connectClient(first) { connected = true; break }
            Thread.sleep(forTimeInterval: 0.01)
        }
        XCTAssertTrue(connected)
        XCTAssertTrue(connectClient(second))
        var timeout = timeval(tv_sec: 2, tv_usec: 0)
        setsockopt(second, SOL_SOCKET, SO_RCVTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size))

        func publish(_ titles: [String], to fd: Int32) throws {
            let items = titles.enumerated().map { index, title in
                ["tabId": 1, "frameId": 0, "index": index, "title": title, "playing": true] as [String: Any]
            }
            var data = try JSONSerialization.data(withJSONObject: ["v": 1, "type": "sessions", "sessions": items])
            data.append(10)
            XCTAssertEqual(data.withUnsafeBytes { write(fd, $0.baseAddress, $0.count) }, data.count)
        }
        try publish(["First video"], to: first)
        try publish(["Second video", "Second audio"], to: second)
        wait(for: [sent], timeout: 3)
        var bytes = [UInt8](repeating: 0, count: 512)
        let count = read(second, &bytes, bytes.count)
        XCTAssertGreaterThan(count, 0)
        if count > 0 {
            let command = try JSONSerialization.jsonObject(with: Data(bytes.prefix(count))) as? [String: Any]
            XCTAssertEqual(command?["action"] as? String, "pause")
            XCTAssertEqual(command?["index"] as? Int, 1)
        }
        XCTAssertEqual(recv(first, &bytes, bytes.count, MSG_DONTWAIT), -1)
        shutdown(second, SHUT_RDWR)
        shutdown(first, SHUT_RDWR)
        wait(for: [disconnected], timeout: 3)
        self.server = nil
    }

    private var server: BrowserSocketServer?

    private func sendPause(to target: BrowserMediaTarget) {
        server?.sendCommand(action: "pause", target: target, value: 0)
    }
}
