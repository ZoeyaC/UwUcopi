import SwiftUI

// MARK: - Liquid Glass (iOS 26 style)

/// Clear, white-tinted transparent glass — like looking through clean glass.
/// Barely frosted, subtly luminous.
struct GlassBackground: ViewModifier {

    var cornerRadius: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .background(
                .thinMaterial,
                in: RoundedRectangle(cornerRadius: cornerRadius)
            )
            // White luminous wash — the "transparent glass" feel
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color.white.opacity(0.08))
                    .allowsHitTesting(false)
            }
            // Ultra-subtle pink whisper
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.015))
                    .allowsHitTesting(false)
            }
            // Clean glass edge
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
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
                in: RoundedRectangle(cornerRadius: 10)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.white.opacity(0.06))
                    .allowsHitTesting(false)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.01))
                    .allowsHitTesting(false)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                    .allowsHitTesting(false)
            }
    }
}

// MARK: - Convenience

extension View {
    func glassBackground(cornerRadius: CGFloat = 14) -> some View {
        modifier(GlassBackground(cornerRadius: cornerRadius))
    }

    func cardBackground() -> some View {
        modifier(CardBackground())
    }
}
