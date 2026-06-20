import SwiftUI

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
