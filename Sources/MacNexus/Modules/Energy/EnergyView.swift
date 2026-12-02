import SwiftUI
struct EnergyView: View {
    @ObservedObject var store: SystemStore
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            ModuleHeader(title: "Nexus Energy", subtitle: "Read battery status and power source.")
            if let battery = store.battery { Text("\(battery)%").font(.system(size: 50, weight: .bold)); ProgressView(value: Double(battery), total: 100); Text(store.charging ? "Charging" : "Not charging") } else { Text("Battery information unavailable.") }
            Text("Source: \(store.powerSource)")
            Text("Thermal pressure: \(store.thermal)")
            ModuleNote(text: "Read-only. Battery health, energy history and charging controls are not implemented.")
        }
    }
}
