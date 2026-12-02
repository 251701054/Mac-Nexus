import SwiftUI
import IOKit.ps

@MainActor final class SystemStore: ObservableObject {
    @Published private(set) var cores = 0
    @Published private(set) var memoryGB = 0.0
    @Published private(set) var thermal = "Unknown"
    @Published private(set) var uptime = 0.0
    @Published private(set) var battery: Int?
    @Published private(set) var powerSource = "Unknown"
    @Published private(set) var charging = false
    func refresh() {
        let p = ProcessInfo.processInfo
        cores = p.activeProcessorCount; memoryGB = Double(p.physicalMemory) / 1_073_741_824; uptime = p.systemUptime
        switch p.thermalState { case .nominal: thermal = "Nominal"; case .fair: thermal = "Fair"; case .serious: thermal = "Serious"; case .critical: thermal = "Critical"; @unknown default: thermal = "Unknown" }
        battery = nil; charging = false; powerSource = "Unknown"
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(), let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return }
        for source in list {
            guard let d = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any], let current = d[kIOPSCurrentCapacityKey] as? Int, let max = d[kIOPSMaxCapacityKey] as? Int, max > 0 else { continue }
            battery = Int(Double(current) / Double(max) * 100); charging = d[kIOPSIsChargingKey] as? Bool ?? false; powerSource = d[kIOPSPowerSourceStateKey] as? String ?? "Unknown"; break
        }
    }
}
struct PulseView: View {
    @ObservedObject var store: SystemStore
    var compact = false
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !compact { ModuleHeader(title: "Nexus Pulse", subtitle: "Live system facts through public macOS APIs.") }
            Grid(alignment: .leading, horizontalSpacing: 25, verticalSpacing: 10) {
                GridRow { Text("Active CPU cores"); Text("\(store.cores)").bold() }
                GridRow { Text("Physical memory"); Text(String(format: "%.1f GiB", store.memoryGB)).bold() }
                GridRow { Text("Thermal pressure"); Text(store.thermal).bold() }
                GridRow { Text("Uptime"); Text(String(format: "%.1f hours", store.uptime / 3600)).bold() }
            }
            if !compact { ModuleNote(text: "Physical memory is capacity, not live RAM usage. CPU/GPU load, temperatures and process history are pending.") }
        }
    }
}
