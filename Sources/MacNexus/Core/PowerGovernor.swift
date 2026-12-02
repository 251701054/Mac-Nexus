import Foundation
import Combine

enum MemoryPressureState: String {
    case normal = "Normal"
    case warning = "Warning"
    case critical = "Critical"
}

enum NexusEvent {
    case mediaChanged(activeCount: Int)
    case powerChanged(profile: PowerProfile, thermal: ProcessInfo.ThermalState, memory: MemoryPressureState)
    case shelfChanged(count: Int)
    case faceStatusChanged(active: Bool, verified: Bool?)
    case timerUpdated(remainingSeconds: Int?)
}

@MainActor final class PowerGovernor: ObservableObject {
    @Published private(set) var thermalState: ProcessInfo.ThermalState = ProcessInfo.processInfo.thermalState
    @Published private(set) var memoryPressure: MemoryPressureState = .normal
    @Published var profile: PowerProfile = .balanced

    let events = PassthroughSubject<NexusEvent, Never>()
    private var thermalObserver: NSObjectProtocol?
    private var memorySource: DispatchSourceMemoryPressure?

    init() {
        thermalObserver = NotificationCenter.default.addObserver(
            forName: ProcessInfo.thermalStateDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.thermalState = ProcessInfo.processInfo.thermalState
                self.emit()
            }
        }

        let source = DispatchSource.makeMemoryPressureSource(eventMask: [.normal, .warning, .critical], queue: .main)
        source.setEventHandler { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                let data = source.data
                if data.contains(.critical) { self.memoryPressure = .critical }
                else if data.contains(.warning) { self.memoryPressure = .warning }
                else { self.memoryPressure = .normal }
                self.emit()
            }
        }
        source.resume()
        memorySource = source
    }

    deinit {
        if let thermalObserver { NotificationCenter.default.removeObserver(thermalObserver) }
        memorySource?.cancel()
    }

    var isThrottled: Bool {
        thermalState == .serious || thermalState == .critical || memoryPressure == .critical
    }

    var effectiveMonitoringInterval: Double {
        if isThrottled { return max(profile.interval, 5.0) }
        return profile.interval
    }

    var allowsContinuousVisualizers: Bool {
        profile != .eco && !isThrottled
    }

    var allowsBackgroundMediaPolling: Bool {
        profile != .eco && memoryPressure != .critical
    }

    private func emit() {
        events.send(.powerChanged(profile: profile, thermal: thermalState, memory: memoryPressure))
    }
}
