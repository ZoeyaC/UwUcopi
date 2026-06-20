import SwiftUI

// MARK: - Window-level Liquid Glass

/// Full Liquid Glass for the popup window: clear backdrop sampling +
/// chromatic edge dispersion + flowing Fresnel highlight.
struct LiquidGlassWindow: ViewModifier {

    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background {
                LiquidGlassBackdrop(cornerRadius: cornerRadius, material: .menu)
            }
            .chromaticEdge(cornerRadius: cornerRadius)
            .fresnelFlow(cornerRadius: cornerRadius)
    }
}

// MARK: - Card-level Liquid Glass

/// Cards: deeper backdrop, no chromatic edge (clean borders).
struct LiquidGlassCard: ViewModifier {

    func body(content: Content) -> some View {
        content
            .background {
                LiquidGlassBackdrop(cornerRadius: 12, material: .hudWindow)
            }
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
