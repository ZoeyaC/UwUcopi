import SwiftUI

// MARK: - Glass Background Modifier

struct GlassBackground: ViewModifier {

    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background(
                .ultraThinMaterial,
                in: RoundedRectangle(cornerRadius: cornerRadius)
            )
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.06))
                    .allowsHitTesting(false)  // Must NOT intercept mouse events
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.white.opacity(0.15), lineWidth: 0.5)
                    .allowsHitTesting(false)
            }
    }
}

// MARK: - Card Glass Modifier (slightly smaller radius)

struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                .ultraThinMaterial,
                in: RoundedRectangle(cornerRadius: 12)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.04))
                    .allowsHitTesting(false)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
                    .allowsHitTesting(false)
            }
    }
}

// MARK: - Convenience View Extensions

extension View {
    func glassBackground(cornerRadius: CGFloat = 16) -> some View {
        modifier(GlassBackground(cornerRadius: cornerRadius))
    }

    func cardBackground() -> some View {
        modifier(CardBackground())
    }
}
