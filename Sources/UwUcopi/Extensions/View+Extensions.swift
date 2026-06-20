import SwiftUI

// MARK: - Water Glass (window-level)

struct GlassBackground: ViewModifier {

    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background(
                .ultraThinMaterial,
                in: RoundedRectangle(cornerRadius: cornerRadius)
            )
            // Near-invisible pink whisper
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.01))
                    .allowsHitTesting(false)
            }
            // Faintest glass edge
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.white.opacity(0.04), lineWidth: 0.5)
                    .allowsHitTesting(false)
            }
    }
}

// MARK: - Card Glass

struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                .ultraThinMaterial,
                in: RoundedRectangle(cornerRadius: 12)
            )
            // Near-invisible pink whisper
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.01))
                    .allowsHitTesting(false)
            }
            // Faintest edge
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.white.opacity(0.03), lineWidth: 0.5)
                    .allowsHitTesting(false)
            }
    }
}

// MARK: - Convenience

extension View {
    func glassBackground(cornerRadius: CGFloat = 16) -> some View {
        modifier(GlassBackground(cornerRadius: cornerRadius))
    }

    func cardBackground() -> some View {
        modifier(CardBackground())
    }
}
