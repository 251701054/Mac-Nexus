import AppKit

struct PhysicalNotchMetrics: Equatable {
    let screenFrame: NSRect
    let visibleFrame: NSRect
    let notchRect: NSRect
    let hasPhysicalNotch: Bool
    let menuBarHeight: CGFloat

    var centerX: CGFloat { notchRect.midX }
    var topY: CGFloat { screenFrame.maxY }
}

enum NotchGeometry {
    static func preferredScreen(preferNotched: Bool = true) -> NSScreen? {
        if preferNotched, let notched = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) {
            return notched
        }
        let mouse = NSEvent.mouseLocation
        if let underMouse = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) {
            return underMouse
        }
        return NSScreen.main ?? NSScreen.screens.first
    }

    static func metrics(for screen: NSScreen, virtualNotchWidth: CGFloat = 180, virtualNotchHeight: CGFloat = 28) -> PhysicalNotchMetrics {
        let frame = screen.frame
        let visible = screen.visibleFrame
        let safeTop = screen.safeAreaInsets.top
        let menuHeight = max(0, frame.maxY - visible.maxY)

        if safeTop > 0,
           let left = screen.auxiliaryTopLeftArea,
           let right = screen.auxiliaryTopRightArea,
           right.minX > left.maxX {
            let notchWidth = right.minX - left.maxX
            let notchHeight = safeTop
            let rect = NSRect(
                x: left.maxX,
                y: frame.maxY - notchHeight,
                width: notchWidth,
                height: notchHeight
            )
            return PhysicalNotchMetrics(
                screenFrame: frame,
                visibleFrame: visible,
                notchRect: rect,
                hasPhysicalNotch: true,
                menuBarHeight: max(menuHeight, safeTop)
            )
        }

        let height = min(max(virtualNotchHeight, menuHeight > 0 ? menuHeight : virtualNotchHeight), 34)
        let width = virtualNotchWidth
        let rect = NSRect(
            x: frame.midX - width / 2,
            y: frame.maxY - height,
            width: width,
            height: height
        )
        return PhysicalNotchMetrics(
            screenFrame: frame,
            visibleFrame: visible,
            notchRect: rect,
            hasPhysicalNotch: false,
            menuBarHeight: menuHeight
        )
    }

    static func targetRect(
        for state: NotchVisualState,
        metrics: PhysicalNotchMetrics,
        expandedSize: CGSize,
        destination: NotchModuleDestination,
        virtualNotchEnabled: Bool
    ) -> NSRect {
        let size: CGSize
        switch state {
        case .idle:
            if metrics.hasPhysicalNotch {
                // Keep exact physical notch width + thin 4pt bottom lip for hover/drop hit-testing
                size = CGSize(width: metrics.notchRect.width, height: metrics.notchRect.height + 4)
            } else if virtualNotchEnabled {
                size = CGSize(width: 170, height: max(26, metrics.notchRect.height))
            } else {
                // Minimal unobtrusive top-center micro-pill
                size = CGSize(width: 120, height: 18)
            }
        case .compact, .liveActivity:
            let compactHeight = max(metrics.notchRect.height + 6, 38)
            let wingWidth: CGFloat = 112
            size = CGSize(width: metrics.notchRect.width + wingWidth * 2, height: compactHeight)
        case .authentication:
            size = CGSize(width: max(metrics.notchRect.width + 180, 360), height: max(metrics.notchRect.height + 84, 120))
        case .dragAndDrop:
            size = CGSize(width: max(expandedSize.width, 480), height: 240)
        case .expanded:
            let preferredHeight: CGFloat
            switch destination {
            case .module(.pulse), .module(.energy), .module(.shield), .module(.connect):
                preferredHeight = 275
            default:
                preferredHeight = 340
            }
            size = CGSize(width: max(expandedSize.width, 460), height: max(260, expandedSize.height + preferredHeight - 340))
        case .fullWorkspace:
            size = CGSize(width: expandedSize.width + 100, height: expandedSize.height + 100)
        }

        let top = metrics.hasPhysicalNotch ? metrics.topY : min(metrics.topY, metrics.visibleFrame.maxY)
        let width = min(size.width, max(1, metrics.screenFrame.width - 16))
        let height = min(size.height, max(1, top - metrics.visibleFrame.minY - 8))
        let x = min(
            max(metrics.screenFrame.minX + 8, metrics.centerX - width / 2),
            metrics.screenFrame.maxX - width - 8
        )
        return NSRect(x: x, y: top - height, width: width, height: height)
    }
}
