import SwiftUI

/// A hollow dog paw print — four toe pads + one main pad.
/// Designed to be used with `.stroke()` like `HeartIcon`.
///
/// Layout (in a 24×30 unit coordinate space, origin at centre):
///
///     ●  ●     ●  ●      ← four toe pads (small circles, radius 2.5)
///        ●     ●          ← inner toes slightly lower
///           ╰─╯            ← main pad (larger, bean-shaped)
struct PawIcon: Shape {

    /// Number of points per circle / ellipse used for polylines.
    private let segments: Int

    init(segments: Int = 40) {
        self.segments = segments
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()

        let scale = min(rect.width / 24, rect.height / 30)
        let cx = rect.midX
        let cy = rect.midY + scale * 3  // nudge down so the pad is centred

        // ── Main pad ──
        // Approximate a bean/kidney shape with a rounded ellipse.
        // Start a little below centre, wider than tall.
        addEllipse(
            to: &path,
            cx: 0, cy: 4,
            rx: 7, ry: 5.5,
            scale: scale, originX: cx, originY: cy
        )

        // ── Four toe pads ──
        // Arranged in a gentle arc above the main pad.

        // Outer-left toe
        addCircle(to: &path, cx: -6.5, cy: -5.0, r: 2.5,
                  scale: scale, originX: cx, originY: cy)
        // Inner-left toe
        addCircle(to: &path, cx: -2.5, cy: -6.8, r: 2.5,
                  scale: scale, originX: cx, originY: cy)
        // Inner-right toe
        addCircle(to: &path, cx: 2.5, cy: -6.8, r: 2.5,
                  scale: scale, originX: cx, originY: cy)
        // Outer-right toe
        addCircle(to: &path, cx: 6.5, cy: -5.0, r: 2.5,
                  scale: scale, originX: cx, originY: cy)

        return path
    }

    // MARK: - Helpers

    private func addCircle(
        to path: inout Path,
        cx: CGFloat, cy: CGFloat, r: CGFloat,
        scale: CGFloat, originX: CGFloat, originY: CGFloat
    ) {
        let x = originX + cx * scale
        let y = originY + cy * scale
        let radius = r * scale

        // Use a rounded-rect approximation for consistency.
        let ellipse = CGRect(
            x: x - radius,
            y: y - radius,
            width: radius * 2,
            height: radius * 2
        )
        path.addEllipse(in: ellipse)
    }

    private func addEllipse(
        to path: inout Path,
        cx: CGFloat, cy: CGFloat,
        rx: CGFloat, ry: CGFloat,
        scale: CGFloat, originX: CGFloat, originY: CGFloat
    ) {
        let x = originX + cx * scale
        let y = originY + cy * scale
        let w = rx * 2 * scale
        let h = ry * 2 * scale
        let rect = CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h)
        path.addEllipse(in: rect)
    }
}

#Preview {
    PawIcon()
        .stroke(Color.pink, lineWidth: 1.5)
        .frame(width: 80, height: 80)
        .padding()
}
