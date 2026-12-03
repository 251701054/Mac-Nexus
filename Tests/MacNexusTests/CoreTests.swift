#if canImport(Testing)
import Foundation
import Testing
@testable import MacNexus

struct CoreTests {
<<<<<<< HEAD
=======
    @Test func testPlaybackMeterFollowsEnergyAndBass() {
        func meter(frequency: Double, amplitude: Float) -> PlaybackSignal {
            let signal = PlaybackSignal(sampleRate: 48_000)
            let samples = (0..<960).map { index in
                amplitude * Float(sin(2 * .pi * frequency * Double(index) / 48_000))
            }
            for _ in 0..<25 { samples.withUnsafeBufferPointer { signal.process($0) } }
            return signal
        }

        let bass = meter(frequency: 100, amplitude: 0.25)
        let treble = meter(frequency: 4_000, amplitude: 0.25)
        let quiet = meter(frequency: 100, amplitude: 0.02)
        #expect(bass.reading().level > quiet.reading().level)
        #expect(bass.reading().bass > treble.reading().bass)
        let silence = [Float](repeating: 0, count: 960)
        for _ in 0..<30 { silence.withUnsafeBufferPointer { bass.process($0) } }
        #expect(bass.reading().level < 0.01)
    }

>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
    @Test func testFaceMath() {
        #expect(FaceMath.cosine([1, 0], [1, 0]) == 1)
        #expect(FaceMath.cosine([1, 0], [0, 1]) == 0)
        #expect(FaceMath.cosine([0], [1]) == nil)
        #expect(FaceMath.cosine([1], [1, 2]) == nil)
    }

    @Test func testAIRequest() throws {
        let request = try AIClient.request(provider: .openAI, model: "test-model", prompt: "hello", key: "not-a-real-key")
        #expect(request.url?.host == "api.openai.com")
        #expect(request.httpMethod == "POST")
        #expect(throws: (any Error).self) { try AIClient.request(provider: .gemini, model: "../bad", prompt: "hello", key: "test") }
        #expect(throws: (any Error).self) { try AIClient.request(provider: .anthropic, model: "test", prompt: "hello", key: nil) }
        #expect(throws: (any Error).self) { try AIClient.request(provider: .siri, model: "test", prompt: "hello", key: nil) }
    }

    @Test func testProviderParsing() throws {
        let data = Data(#"{"output":[{"content":[{"type":"output_text","text":"hello"}]}]}"#.utf8)
        #expect(try AIClient.text(provider: .openAI, data: data) == "hello")
        let local = Data(#"{"message":{"content":"local"}}"#.utf8)
        #expect(try AIClient.text(provider: .ollama, data: local) == "local")
        let delta = AIClient.streamDelta(provider: .openAI, line: #"data: {"type":"response.output_text.delta","delta":"hi"}"#)
        #expect(delta == "hi")
    }

    @MainActor @Test func testNotchStateMachineAndRouter() {
        let prefs = NotchPreferences()
        prefs.pinExpanded = false
        let sm = NotchStateMachine(preferences: prefs)
        #expect(sm.state == .idle)
        sm.beginDragAndDrop()
        #expect(sm.state == .dragAndDrop)
        #expect(sm.canAutoCollapse == false)
        sm.forceCollapse()
        #expect(sm.state == .idle)

        let router = NotchModuleRouter()
        let allDestinations = NexusCategory.allCases.flatMap { router.destinations(for: $0, preferences: prefs) }
<<<<<<< HEAD
        #expect(allDestinations.count == 16) // 15 modules + Nexus Share
=======
        #expect(allDestinations.count == 13) // 12 modules + Nexus Share
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
    }

    @Test func testNotchGeometryTargetRect() {
        let metrics = PhysicalNotchMetrics(
            screenFrame: NSRect(x: 0, y: 0, width: 1710, height: 1107),
            visibleFrame: NSRect(x: 0, y: 0, width: 1710, height: 1073.5),
            notchRect: NSRect(x: 762.5, y: 1073.5, width: 185, height: 33.5),
            hasPhysicalNotch: true,
            menuBarHeight: 33.5
        )
        let idle = NotchGeometry.targetRect(
            for: .idle, metrics: metrics,
            expandedSize: CGSize(width: 540, height: 360),
            destination: .module(.media),
            virtualNotchEnabled: true
        )
        #expect(idle.maxY == 1107)
        #expect(idle.width == 185)
        let expanded = NotchGeometry.targetRect(
            for: .expanded, metrics: metrics,
            expandedSize: CGSize(width: 540, height: 360),
            destination: .module(.media),
            virtualNotchEnabled: true
        )
        #expect(expanded.maxY == 1107)
        #expect(expanded.width == 540)
        #expect(expanded.height == 360)
        let pulse = NotchGeometry.targetRect(
            for: .expanded, metrics: metrics,
            expandedSize: CGSize(width: 540, height: 360),
            destination: .module(.pulse),
            virtualNotchEnabled: true
        )
        #expect(pulse.maxY == expanded.maxY)
        #expect(pulse.height < expanded.height)
    }
}
#elseif canImport(XCTest)
import XCTest
@testable import MacNexus
final class CoreTests: XCTestCase {
    func testFaceMath() {
        XCTAssertEqual(FaceMath.cosine([1,0],[1,0]), 1)
        XCTAssertEqual(FaceMath.cosine([1,0],[0,1]), 0)
        XCTAssertNil(FaceMath.cosine([0],[1]))
        XCTAssertNil(FaceMath.cosine([1],[1,2]))
    }
    func testAIRequest() throws {
        let request = try AIClient.request(provider: .openAI, model: "test-model", prompt: "hello", key: "not-a-real-key")
        XCTAssertEqual(request.url?.host, "api.openai.com")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertThrowsError(try AIClient.request(provider: .gemini, model: "../bad", prompt: "hello", key: "test"))
        XCTAssertThrowsError(try AIClient.request(provider: .anthropic, model: "test", prompt: "hello", key: nil))
        XCTAssertThrowsError(try AIClient.request(provider: .siri, model: "test", prompt: "hello", key: nil))
    }
    func testProviderParsing() throws {
        let data = Data(#"{"output":[{"content":[{"type":"output_text","text":"hello"}]}]}"#.utf8)
        XCTAssertEqual(try AIClient.text(provider: .openAI, data: data), "hello")
        let local = Data(#"{"message":{"content":"local"}}"#.utf8)
        XCTAssertEqual(try AIClient.text(provider: .ollama, data: local), "local")
    }
}
#endif
