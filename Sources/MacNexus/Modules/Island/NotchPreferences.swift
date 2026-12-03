import Foundation
import SwiftUI

@MainActor final class NotchPreferences: ObservableObject {
    @Published var hoverExpansionEnabled: Bool { didSet { save() } }
    @Published var hoverDelay: Double { didSet { save() } }
    @Published var collapseDelay: Double { didSet { save() } }
    @Published var pinExpanded: Bool { didSet { save() } }
    @Published var virtualNotchOnNonNotchDisplays: Bool { didSet { save() } }
    @Published var showDockIcon: Bool { didSet { save() } }
    @Published var showMenuBarIcon: Bool { didSet { save() } }
    @Published var launchAtLogin: Bool { didSet { save() } }
    @Published var animationSpeed: Double { didSet { save() } }
    @Published var expandedWidth: Double { didSet { save() } }
    @Published var expandedHeight: Double { didSet { save() } }
    @Published var favoriteModules: [NexusModule] { didSet { save() } }
    @Published var moduleOrder: [NexusModule] { didSet { save() } }
    @Published var hasCompletedOnboarding: Bool { didSet { save() } }

    private struct Snapshot: Codable {
        var hoverExpansionEnabled: Bool
        var hoverDelay: Double
        var collapseDelay: Double
        var pinExpanded: Bool
        var virtualNotchOnNonNotchDisplays: Bool
        var showDockIcon: Bool
        var showMenuBarIcon: Bool
        var launchAtLogin: Bool
        var animationSpeed: Double
        var expandedWidth: Double
        var expandedHeight: Double
<<<<<<< HEAD
        var favoriteModules: [NexusModule]
        var moduleOrder: [NexusModule]
=======
        var favoriteModules: [String]
        var moduleOrder: [String]
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
        var hasCompletedOnboarding: Bool
    }

    private let key = "nexus.notch.preferences.v1"
    private var loading = false

    init() {
        loading = true
        defer { loading = false }
        if let data = UserDefaults.standard.data(forKey: key),
           let s = try? JSONDecoder().decode(Snapshot.self, from: data) {
            hoverExpansionEnabled = s.hoverExpansionEnabled
            hoverDelay = s.hoverDelay
            collapseDelay = s.collapseDelay
            pinExpanded = s.pinExpanded
            virtualNotchOnNonNotchDisplays = s.virtualNotchOnNonNotchDisplays
            showDockIcon = s.showDockIcon
            showMenuBarIcon = s.showMenuBarIcon
            launchAtLogin = s.launchAtLogin
            animationSpeed = s.animationSpeed
            expandedWidth = s.expandedWidth
            expandedHeight = s.expandedHeight
<<<<<<< HEAD
            favoriteModules = s.favoriteModules
            moduleOrder = s.moduleOrder
=======
            favoriteModules = s.favoriteModules.compactMap(NexusModule.init(rawValue:))
            moduleOrder = s.moduleOrder.compactMap(NexusModule.init(rawValue:))
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            hasCompletedOnboarding = s.hasCompletedOnboarding
        } else {
            hoverExpansionEnabled = true
            hoverDelay = 0.18
            collapseDelay = 0.45
            pinExpanded = false
            virtualNotchOnNonNotchDisplays = true
            showDockIcon = false
            showMenuBarIcon = true
            launchAtLogin = false
            animationSpeed = 1.0
            expandedWidth = 540
            expandedHeight = 360
<<<<<<< HEAD
            favoriteModules = [.media, .shelf, .ai, .pulse, .face]
=======
            favoriteModules = [.media, .shelf, .pulse, .face]
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            moduleOrder = NexusModule.allCases.filter { $0 != .island }
            hasCompletedOnboarding = false
        }
    }

    func toggleFavorite(_ module: NexusModule) {
        if let idx = favoriteModules.firstIndex(of: module) {
            favoriteModules.remove(at: idx)
        } else {
            favoriteModules.append(module)
        }
    }

    private func save() {
        guard !loading else { return }
        let s = Snapshot(
            hoverExpansionEnabled: hoverExpansionEnabled,
            hoverDelay: hoverDelay,
            collapseDelay: collapseDelay,
            pinExpanded: pinExpanded,
            virtualNotchOnNonNotchDisplays: virtualNotchOnNonNotchDisplays,
            showDockIcon: showDockIcon,
            showMenuBarIcon: showMenuBarIcon,
            launchAtLogin: launchAtLogin,
            animationSpeed: animationSpeed,
            expandedWidth: expandedWidth,
            expandedHeight: expandedHeight,
<<<<<<< HEAD
            favoriteModules: favoriteModules,
            moduleOrder: moduleOrder,
=======
            favoriteModules: favoriteModules.map(\.rawValue),
            moduleOrder: moduleOrder.map(\.rawValue),
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            hasCompletedOnboarding: hasCompletedOnboarding
        )
        if let data = try? JSONEncoder().encode(s) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
