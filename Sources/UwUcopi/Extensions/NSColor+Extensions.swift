import AppKit

extension NSColor {
    /// Ultra-light pink tint for the glass overlay.
    /// Matches `Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.06)`.
    static let uwuPinkTint = NSColor(
        calibratedRed: 1.0,
        green: 0.82,
        blue: 0.86,
        alpha: 0.06
    )

    /// Accent pink for interactive elements.
    static let uwuPinkAccent = NSColor(
        calibratedRed: 1.0,
        green: 0.45,
        blue: 0.55,
        alpha: 1.0
    )
}
