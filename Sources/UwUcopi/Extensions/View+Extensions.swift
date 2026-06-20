import SwiftUI
import AppKit

// MARK: - Overlay Scroller Patcher

/// Patches all NSScrollViews to use overlay-style transparent scroll bars.
struct ScrollerPatcher: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { NSView() }
    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            patchScrollViews(in: nsView.window?.contentView)
        }
    }
    private func patchScrollViews(in root: NSView?) {
        guard let root else { return }
        if let scroll = root as? NSScrollView {
            scroll.scrollerStyle = .overlay
        }
        for sub in root.subviews {
            patchScrollViews(in: sub)
        }
    }
}

// MARK: - Glass Convenience (delegates to Liquid Glass)

extension View {
    /// Window-level Liquid Glass: backdrop sampling + chromatic edge + Fresnel flow.
    func glassBackground(cornerRadius: CGFloat = 16) -> some View {
        self.liquidGlassWindow(cornerRadius: cornerRadius)
    }

    /// Card-level Liquid Glass: backdrop sampling + subtle chromatic edge.
    func cardBackground() -> some View {
        self.liquidGlassCard()
    }
}

