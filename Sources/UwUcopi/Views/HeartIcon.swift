import SwiftUI
import AppKit

/// A hollow heart outline shape for the UwUcopi icon.
struct HeartIcon: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height

        // Normalized heart bezier — fits within the rect
        // Bottom tip
        path.move(to: CGPoint(x: w * 0.5, y: h * 0.9))

        // Right side: bottom tip → right lobe
        path.addCurve(
            to: CGPoint(x: w * 0.85, y: h * 0.3),
            control1: CGPoint(x: w * 0.95, y: h * 0.65),
            control2: CGPoint(x: w * 0.95, y: h * 0.35)
        )

        // Right lobe → center dip
        path.addCurve(
            to: CGPoint(x: w * 0.5, y: h * 0.18),
            control1: CGPoint(x: w * 0.72, y: h * 0.08),
            control2: CGPoint(x: w * 0.5, y: h * 0.05)
        )

        // Center dip → left lobe
        path.addCurve(
            to: CGPoint(x: w * 0.15, y: h * 0.3),
            control1: CGPoint(x: w * 0.5, y: h * 0.05),
            control2: CGPoint(x: w * 0.28, y: h * 0.08)
        )

        // Left lobe → bottom tip
        path.addCurve(
            to: CGPoint(x: w * 0.5, y: h * 0.9),
            control1: CGPoint(x: w * 0.05, y: h * 0.35),
            control2: CGPoint(x: w * 0.05, y: h * 0.65)
        )

        path.closeSubpath()
        return path
    }

    /// Render the heart shape to an NSImage suitable for menu bar use.
    /// - Parameters:
    ///   - size: The image size in points (default 18 for menu bar).
    ///   - strokeWidth: Width of the outline stroke.
    /// - Returns: A template NSImage (adapts to light/dark menu bar).
    static func templateImage(size: CGFloat = 18, strokeWidth: CGFloat = 1.8) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size))
        image.isTemplate = true

        image.lockFocus()

        let inset = strokeWidth / 2
        let drawRect = NSRect(
            x: inset,
            y: inset,
            width: size - strokeWidth,
            height: size - strokeWidth
        )

        let path = NSBezierPath()
        let w = drawRect.width
        let h = drawRect.height

        // Bottom tip
        path.move(to: NSPoint(x: drawRect.minX + w * 0.5, y: drawRect.minY + h * 0.9))

        // Right side
        path.curve(
            to: NSPoint(x: drawRect.minX + w * 0.85, y: drawRect.minY + h * 0.3),
            controlPoint1: NSPoint(x: drawRect.minX + w * 0.95, y: drawRect.minY + h * 0.65),
            controlPoint2: NSPoint(x: drawRect.minX + w * 0.95, y: drawRect.minY + h * 0.35)
        )

        // Right lobe → center dip
        path.curve(
            to: NSPoint(x: drawRect.minX + w * 0.5, y: drawRect.minY + h * 0.18),
            controlPoint1: NSPoint(x: drawRect.minX + w * 0.72, y: drawRect.minY + h * 0.08),
            controlPoint2: NSPoint(x: drawRect.minX + w * 0.5, y: drawRect.minY + h * 0.05)
        )

        // Center dip → left lobe
        path.curve(
            to: NSPoint(x: drawRect.minX + w * 0.15, y: drawRect.minY + h * 0.3),
            controlPoint1: NSPoint(x: drawRect.minX + w * 0.5, y: drawRect.minY + h * 0.05),
            controlPoint2: NSPoint(x: drawRect.minX + w * 0.28, y: drawRect.minY + h * 0.08)
        )

        // Left lobe → bottom tip
        path.curve(
            to: NSPoint(x: drawRect.minX + w * 0.5, y: drawRect.minY + h * 0.9),
            controlPoint1: NSPoint(x: drawRect.minX + w * 0.05, y: drawRect.minY + h * 0.35),
            controlPoint2: NSPoint(x: drawRect.minX + w * 0.05, y: drawRect.minY + h * 0.65)
        )

        path.close()
        path.lineWidth = strokeWidth
        path.lineJoinStyle = .round
        path.lineCapStyle = .round

        NSColor.black.setStroke()
        path.stroke()

        image.unlockFocus()
        return image
    }
}

#Preview {
    HeartIcon()
        .stroke(Color.pink, lineWidth: 2)
        .frame(width: 100, height: 100)
        .padding()
}
