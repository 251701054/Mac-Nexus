import SwiftUI

enum NexusModule: String, CaseIterable, Identifiable, Codable {
<<<<<<< HEAD
    case island = "Nexus Island", media = "Nexus Media", face = "Nexus Face", ai = "Nexus AI"
    case pulse = "Nexus Pulse", shield = "Nexus Shield", energy = "Nexus Energy", files = "Nexus Files"
    case audio = "Nexus Audio", clip = "Nexus Clip", space = "Nexus Space", connect = "Nexus Connect"
    case flow = "Nexus Flow", terminal = "Nexus Terminal", shelf = "Nexus Shelf"
=======
    case island = "Nexus Island", media = "Nexus Media", face = "Nexus Face"
    case pulse = "Nexus Pulse", shield = "Nexus Shield", energy = "Nexus Energy", files = "Nexus Files"
    case audio = "Nexus Audio", clip = "Nexus Clip", space = "Nexus Space", connect = "Nexus Connect"
    case shelf = "Nexus Shelf"
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
    var id: String { rawValue }
    var shortName: String {
        rawValue.replacingOccurrences(of: "Nexus ", with: "")
    }
    var icon: String {
        switch self {
        case .island: "rectangle.topthird.inset.filled"
        case .media: "play.rectangle"
        case .face: "faceid"
<<<<<<< HEAD
        case .ai: "sparkles"
=======
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
        case .pulse: "waveform.path.ecg"
        case .shield: "shield.lefthalf.filled"
        case .energy: "battery.75percent"
        case .files: "folder"
        case .audio: "slider.horizontal.3"
        case .clip: "clipboard"
        case .space: "macwindow"
        case .connect: "iphone.and.arrow.forward"
<<<<<<< HEAD
        case .flow: "bolt"
        case .terminal: "terminal"
=======
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
        case .shelf: "tray.full"
        }
    }
    var category: NexusCategory {
        switch self {
        case .media, .audio: .media
<<<<<<< HEAD
        case .ai, .terminal, .flow: .intelligence
=======
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
        case .shelf, .files, .clip: .files
        case .pulse, .energy, .space, .connect, .island: .system
        case .face, .shield: .security
        }
    }
}

enum NexusCategory: String, CaseIterable, Identifiable {
    case media = "MEDIA"
<<<<<<< HEAD
    case intelligence = "INTELLIGENCE"
=======
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
    case files = "FILES"
    case system = "SYSTEM"
    case security = "SECURITY"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .media: "music.note.list"
<<<<<<< HEAD
        case .intelligence: "sparkles"
=======
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
        case .files: "tray.2"
        case .system: "cpu"
        case .security: "lock.shield"
        }
    }
}

enum NotchModuleDestination: Hashable, Identifiable {
    case module(NexusModule)
    case share
    var id: String {
        switch self {
        case .module(let m): m.rawValue
        case .share: "Nexus Share"
        }
    }
    var title: String {
        switch self {
        case .module(let m): m.shortName
        case .share: "Share"
        }
    }
    var icon: String {
        switch self {
        case .module(let m): m.icon
        case .share: "square.and.arrow.up"
        }
    }
    var category: NexusCategory {
        switch self {
        case .module(let m): m.category
        case .share: .files
        }
    }
}

enum PowerProfile: String, CaseIterable, Identifiable, Codable {
    case eco = "Eco", balanced = "Balanced", performance = "Performance", unleashed = "Unleashed"
    var id: String { rawValue }
    var interval: Double { switch self { case .eco: 10; case .balanced: 3; case .performance: 1; case .unleashed: 0.5 } }
    var summary: String {
        switch self {
<<<<<<< HEAD
        case .eco: "Minimal polling, animations throttled, on-demand ML/AI."
=======
        case .eco: "Minimal polling, animations throttled, on-demand face processing."
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
        case .balanced: "Moderate monitoring, smooth notch animations, smart scheduling."
        case .performance: "Fast telemetry, responsive audio/media sync within thermal limits."
        case .unleashed: "Maximum practical responsiveness guarded by thermal & memory pressure."
        }
    }
}

enum NexusTheme {
    static let notchBlack = Color(red: 0, green: 0, blue: 0)
    static let obsidian = Color(red: 8/255, green: 9/255, blue: 13/255)
    static let graphite = Color(red: 23/255, green: 26/255, blue: 35/255)
    static let violet = Color(red: 120/255, green: 86/255, blue: 255/255)
    static let cyan = Color(red: 0, green: 217/255, blue: 255/255)
    static let mint = Color(red: 57/255, green: 229/255, blue: 140/255)
    static let alertRed = Color(red: 255/255, green: 73/255, blue: 108/255)
}

struct ModuleHeader: View {
    let title: String; let subtitle: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.headline.bold())
            Text(subtitle).font(.caption).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ModuleNote: View {
    let text: String
    var body: some View { Label(text, systemImage: "info.circle").font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading) }
}
