import SwiftUI
import AppKit

/// macOS 26 native backdrop-sampling glass layer.
/// Uses the most advanced system material available for real-time
/// wallpaper blur, replacing the old static `.ultraThinMaterial`.
struct LiquidGlassBackdrop: NSViewRepresentable {

    var cornerRadius: CGFloat = 16

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()

        // Use the newest system material — auto-upgrades on macOS 26.
        view.material = .hudWindow         // deepest backdrop sampling
        view.blendingMode = .behindWindow  // sample desktop wallpaper
        view.state = .active               // always live, never static
        view.isEmphasized = false
        view.wantsLayer = true

        // Enable corner masking.
        view.layer?.cornerRadius = cornerRadius
        view.layer?.masksToBounds = true
        view.layer?.cornerCurve = .continuous

        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.layer?.cornerRadius = cornerRadius
    }
}
