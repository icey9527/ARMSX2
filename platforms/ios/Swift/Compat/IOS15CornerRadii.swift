import SwiftUI
import UIKit

struct IOS15CornerRadii {
    var topLeading: CGFloat
    var bottomLeading: CGFloat
    var bottomTrailing: CGFloat
    var topTrailing: CGFloat

    init(
        topLeading: CGFloat,
        bottomLeading: CGFloat,
        bottomTrailing: CGFloat,
        topTrailing: CGFloat
    ) {
        self.topLeading = topLeading
        self.bottomLeading = bottomLeading
        self.bottomTrailing = bottomTrailing
        self.topTrailing = topTrailing
    }
}

struct IOS15UnevenRoundedRectangle: Shape {
    let cornerRadii: IOS15CornerRadii

    func path(in rect: CGRect) -> Path {
        let tl = max(0, cornerRadii.topLeading)
        let tr = max(0, cornerRadii.topTrailing)
        let bl = max(0, cornerRadii.bottomLeading)
        let br = max(0, cornerRadii.bottomTrailing)

        let scale = min(
            1,
            rect.width / max(1, tl + tr, bl + br),
            rect.height / max(1, tl + bl, tr + br)
        )

        let a = tl * scale
        let b = tr * scale
        let c = br * scale
        let d = bl * scale

        var path = Path()

        path.move(to: CGPoint(x: rect.minX + a, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - b, y: rect.minY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + b),
            control: CGPoint(x: rect.maxX, y: rect.minY)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - c))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - c, y: rect.maxY),
            control: CGPoint(x: rect.maxX, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.minX + d, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY - d),
            control: CGPoint(x: rect.minX, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + a))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + a, y: rect.minY),
            control: CGPoint(x: rect.minX, y: rect.minY)
        )
        path.closeSubpath()

        return path
    }
}