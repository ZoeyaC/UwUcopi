import SwiftUI

// MARK: - Window-level Liquid Glass

/// Full Liquid Glass for the popup window: backdrop sampling +
/// chromatic edge dispersion + flowing Fresnel highlight.
struct LiquidGlassWindow: ViewModifier {

    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background {
                LiquidGlassBackdrop(cornerRadius: cornerRadius)
            }
            .chromaticEdge(cornerRadius: cornerRadius)
            .fresnelFlow(cornerRadius: cornerRadius)
    }
}

// MARK: - Card-level Liquid Glass

/// Lighter Liquid Glass for cards: backdrop sampling + subtle chromatic edge.
struct LiquidGlassCard: ViewModifier {

    func body(content: Content) -> some View {
        content
            .background {
                LiquidGlassBackdrop(cornerRadius: 12)
            }
            .chromaticEdge(cornerRadius: 12)
    }
}

// MARK: - Convenience

extension View {
    func liquidGlassWindow(cornerRadius: CGFloat = 16) -> some View {
        modifier(LiquidGlassWindow(cornerRadius: cornerRadius))
    }

    func liquidGlassCard() -> some View {
        modifier(LiquidGlassCard())
    }
}
