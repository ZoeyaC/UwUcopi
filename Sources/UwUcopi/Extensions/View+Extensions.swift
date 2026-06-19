import SwiftUI

// MARK: - Liquid Glass Background Modifier (iOS 26 / macOS 26 style)

/// Liquid Glass — more transparent and fluid than traditional frosted glass.
/// Uses `.thinMaterial` for higher transparency, with a barely-there pink tint
/// and subtle dynamic border.
struct GlassBackground: ViewModifier {

    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background(
                .thinMaterial,  // ← more transparent than .ultraThinMaterial
                in: RoundedRectangle(cornerRadius: cornerRadius)
            )
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.03))
                    .allowsHitTesting(false)
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                    .allowsHitTesting(false)
            }
    }
}

// MARK: - Card Glass Modifier (Liquid Glass style)

struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                .thinMaterial,
                in: RoundedRectangle(cornerRadius: 10)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.02))
                    .allowsHitTesting(false)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.white.opacity(0.06), lineWidth: 0.5)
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
