import SwiftUI

// MARK: - Liquid Glass (window-level)

/// Transparent glass with a soft pink tint — clear like glass, subtly pink.
struct GlassBackground: ViewModifier {

    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background(
                .thinMaterial,
                in: RoundedRectangle(cornerRadius: cornerRadius)
            )
            // Soft pink tint
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.06))
                    .allowsHitTesting(false)
            }
            // Glass edge highlight
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.white.opacity(0.15), lineWidth: 0.5)
                    .allowsHitTesting(false)
            }
    }
}

// MARK: - Card Glass

struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                .thinMaterial,
                in: RoundedRectangle(cornerRadius: 12)
            )
            // Card shadow (subtle depth)
            .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
            // Soft pink tint
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.04))
                    .allowsHitTesting(false)
            }
            // Glass edge
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.white.opacity(0.10), lineWidth: 0.5)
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
