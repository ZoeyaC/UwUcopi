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
            // Subtle white underlay — reduces transparency ~5%
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color.white.opacity(0.04))
                    .allowsHitTesting(false)
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.10))
                    .allowsHitTesting(false)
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
            // Subtle white underlay
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white.opacity(0.03))
                    .allowsHitTesting(false)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.06))
                    .allowsHitTesting(false)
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
