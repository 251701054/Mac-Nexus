import SwiftUI

struct NotchShape: Shape {
    var topCornerRadius: CGFloat
    var bottomCornerRadius: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(topCornerRadius, bottomCornerRadius) }
        set { topCornerRadius = newValue.first; bottomCornerRadius = newValue.second }
    }

    func path(in rect: CGRect) -> Path {
        let topR = min(topCornerRadius, rect.height / 2, rect.width / 4)
        let botR = min(bottomCornerRadius, rect.height / 2, rect.width / 4)
        var p = Path()

        // Start flush at top-left outer ear
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        // Top straight edge across screen top bezel
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))

        if topR > 0.5 {
            p.addQuadCurve(
                to: CGPoint(x: rect.maxX - topR, y: rect.minY + topR),
                control: CGPoint(x: rect.maxX - topR, y: rect.minY)
            )
        }

        // Right vertical side down to bottom-right curve
        p.addLine(to: CGPoint(x: rect.maxX - topR, y: rect.maxY - botR))
        p.addQuadCurve(
            to: CGPoint(x: rect.maxX - topR - botR, y: rect.maxY),
            control: CGPoint(x: rect.maxX - topR, y: rect.maxY)
        )

        // Bottom edge
        p.addLine(to: CGPoint(x: rect.minX + topR + botR, y: rect.maxY))
        p.addQuadCurve(
            to: CGPoint(x: rect.minX + topR, y: rect.maxY - botR),
            control: CGPoint(x: rect.minX + topR, y: rect.maxY)
        )

        // Left vertical side back up to top-left concave ear
        p.addLine(to: CGPoint(x: rect.minX + topR, y: rect.minY + topR))
        if topR > 0.5 {
            p.addQuadCurve(
                to: CGPoint(x: rect.minX, y: rect.minY),
                control: CGPoint(x: rect.minX + topR, y: rect.minY)
            )
        }
        p.closeSubpath()
        return p
    }
}
