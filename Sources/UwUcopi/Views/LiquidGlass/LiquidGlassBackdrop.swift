import SwiftUI
import AppKit

/// macOS 26 native backdrop-sampling glass layer.
/// Uses `.hudWindow` material with `.behindWindow` blending mode
/// for real-time desktop wallpaper blur — the "backdrop-filter" of Liquid Glass.
struct LiquidGlassBackdrop: NSViewRepresentable {

    var cornerRadius: CGFloat = 16

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()

        // .hudWindow gives the deepest backdrop sampling available.
        view.material = .hudWindow
        // .behindWindow samples whatever is behind the window (desktop wallpaper).
        view.blendingMode = .behindWindow
        // .active ensures live rendering, never falling back to a static snapshot.
        view.state = .active
        view.isEmphasized = false
        view.wantsLayer = true

        view.layer?.cornerRadius = cornerRadius
        view.layer?.masksToBounds = true
        view.layer?.cornerCurve = .continuous

        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.layer?.cornerRadius = cornerRadius
    }
}
