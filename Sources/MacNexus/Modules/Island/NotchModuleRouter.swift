import SwiftUI

@MainActor final class NotchModuleRouter: ObservableObject {
    @Published var selectedCategory: NexusCategory = .media
    @Published var destination: NotchModuleDestination = .module(.media)

    func destinations(for category: NexusCategory, preferences: NotchPreferences) -> [NotchModuleDestination] {
        let base: [NotchModuleDestination]
        switch category {
        case .media:
            base = [.module(.media), .module(.audio)]
<<<<<<< HEAD
        case .intelligence:
            base = [.module(.ai), .module(.terminal), .module(.flow)]
=======
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
        case .files:
            base = [.module(.shelf), .share, .module(.files), .module(.clip)]
        case .system:
            base = [.module(.pulse), .module(.energy), .module(.space), .module(.connect), .module(.island)]
        case .security:
            base = [.module(.face), .module(.shield)]
        }

        let orderIndex = Dictionary(uniqueKeysWithValues: preferences.moduleOrder.enumerated().map { ($1, $0) })
        return base.sorted { a, b in
            let ia: Int
            let ib: Int
            switch a {
            case .module(let m): ia = orderIndex[m] ?? 999
            case .share: ia = (orderIndex[.shelf] ?? 998) + 1
            }
            switch b {
            case .module(let m): ib = orderIndex[m] ?? 999
            case .share: ib = (orderIndex[.shelf] ?? 998) + 1
            }
            if ia == ib { return a.title < b.title }
            return ia < ib
        }
    }

    func select(_ dest: NotchModuleDestination) {
        destination = dest
        selectedCategory = dest.category
    }

    func selectCategory(_ category: NexusCategory, preferences: NotchPreferences) {
        selectedCategory = category
        if destination.category != category, let first = destinations(for: category, preferences: preferences).first {
            destination = first
        }
    }

    func stepDestination(by delta: Int, preferences: NotchPreferences) {
        let list = destinations(for: selectedCategory, preferences: preferences)
        guard !list.isEmpty else { return }
        if let current = list.firstIndex(of: destination) {
            let next = (current + delta + list.count) % list.count
            destination = list[next]
        } else {
            let cats = NexusCategory.allCases
            if let cIdx = cats.firstIndex(of: selectedCategory) {
                let nextCat = cats[(cIdx + delta + cats.count) % cats.count]
                selectCategory(nextCat, preferences: preferences)
            }
        }
    }

    var requiresKeyboardInput: Bool {
        switch destination {
<<<<<<< HEAD
        case .module(.ai), .module(.terminal), .module(.files):
=======
        case .module(.files):
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
            return true
        default:
            return false
        }
    }
}
