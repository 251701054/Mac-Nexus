import Foundation

enum NotchVisualState: String, Equatable {
    case idle
    case compact
    case expanded
    case fullWorkspace
    case dragAndDrop
    case authentication
    case liveActivity

    var isCollapsedOrCompact: Bool {
        self == .idle || self == .compact || self == .liveActivity
    }

    var isOpen: Bool {
        self == .expanded || self == .fullWorkspace || self == .dragAndDrop || self == .authentication
    }
}

enum LiveActivityKind: Equatable {
    case charging(percent: Int)
    case media(title: String, activeCount: Int)
    case fileSharing(status: String)
    case timer(label: String, remainingSeconds: Int)
    case device(name: String)
    case faceCamera(status: String)
    case automation(status: String)

    var priority: Int {
        switch self {
        case .faceCamera: 90
        case .fileSharing: 80
        case .timer: 70
        case .media: 60
        case .charging: 50
        case .device: 40
        case .automation: 30
        }
    }
}
