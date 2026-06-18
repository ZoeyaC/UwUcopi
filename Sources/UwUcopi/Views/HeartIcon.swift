import SwiftUI
import AppKit

/// A hollow heart outline ❤️ — point facing downward.
/// Uses the classical parametric heart curve:
///   x = 16·sin³(t)
///   y = 13·cos(t) − 5·cos(2t) − 2·cos(3t) − cos(4t)
struct HeartIcon: Shape {

    /// Number of sample points along the parametric curve.
    private let sampleCount: Int

    init(sampleCount: Int = 120) {
        self.sampleCount = sampleCount
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()

        // The raw heart spans x ∈ [−16, 16], y ∈ [≈−17.5, ≈13]
        let rawWidth:  CGFloat = 32
        let rawHeight: CGFloat = 30.5   // abs(minY) + maxY ≈ 17.5 + 13

        let scale = min(rect.width / rawWidth, rect.height / rawHeight)

        // Centre of the bounding box, nudged down slightly because the
        // point extends further than the lobes.
        let cx = rect.midX
        let cy = rect.midY + scale * 2.5

        var first = true
        for i in 0...sampleCount {
            let t = Double(i) / Double(sampleCount) * 2.0 * .pi
            let x = 16.0 * pow(sin(t), 3)
            let y = 13.0 * cos(t)
                   -  5.0 * cos(2.0 * t)
                   -  2.0 * cos(3.0 * t)
                   -        cos(4.0 * t)

            let point = CGPoint(
                x: cx + x * scale,
                y: cy - y * scale   // screen Y points down, math Y points up
            )

            if first {
                path.move(to: point)
                first = false
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }

    // MARK: - Menu-bar template image

    /// Renders the hollow heart as a template `NSImage` for the menu bar.
    /// - Parameters:
    ///   - size: Point size of the square image (default 18).
    ///   - strokeWidth: Outline thickness.
    /// - Returns: A template image that auto-adapts to light / dark menu bar.
    static func templateImage(
        size: CGFloat = 18,
        strokeWidth: CGFloat = 1.8
    ) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size))
        image.isTemplate = true

        image.lockFocus()

        let padding  = strokeWidth / 2 + 0.5
        let drawSize = size - padding * 2

        let rawWidth:  CGFloat = 32
        let rawHeight: CGFloat = 30.5
        let scale = min(drawSize / rawWidth, drawSize / rawHeight)

        let cx = size / 2
        let cy = size / 2 + scale * 2.5

        let path = NSBezierPath()
        path.lineWidth     = strokeWidth
        path.lineJoinStyle = .round
        path.lineCapStyle  = .round

        let steps = 80
        var first = true
        for i in 0...steps {
            let t = Double(i) / Double(steps) * 2.0 * .pi
            let x = 16.0 * pow(sin(t), 3)
            let y = 13.0 * cos(t)
                   -  5.0 * cos(2.0 * t)
                   -  2.0 * cos(3.0 * t)
                   -        cos(4.0 * t)

            // AppKit drawing uses bottom-left origin (unlike SwiftUI's top-left).
            // Flip the y-axis so the heart points downward on screen.
            let point = NSPoint(
                x: cx + x * scale,
                y: cy + y * scale
            )

            if first {
                path.move(to: point)
                first = false
            } else {
                path.line(to: point)
            }
        }
        path.close()

        NSColor.black.setStroke()
        path.stroke()

        image.unlockFocus()
        return image
    }
}

#Preview {
    HeartIcon()
        .stroke(Color.pink, lineWidth: 2)
        .frame(width: 120, height: 120)
        .padding()
}
