import SwiftUI

/// Simulates lens chromatic aberration at the glass boundary.
/// RGB channels are displaced slightly: red outward, blue inward,
/// creating the characteristic prismatic fringe of Liquid Glass.
struct ChromaticEdge: ViewModifier {

    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        content
            .overlay {
                // Red fringe — displaced outward
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(.red.opacity(0.12), lineWidth: 1.5)
                    .blur(radius: 0.8)
                    .padding(-1)
                    .allowsHitTesting(false)
            }
            .overlay {
                // Blue fringe — displaced inward
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(.blue.opacity(0.10), lineWidth: 1.0)
                    .blur(radius: 0.6)
                    .padding(1)
                    .allowsHitTesting(false)
            }
            .overlay {
                // Green core — centred
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(.green.opacity(0.06), lineWidth: 0.5)
                    .allowsHitTesting(false)
            }
    }
}

extension View {
    func chromaticEdge(cornerRadius: CGFloat = 16) -> some View {
        modifier(ChromaticEdge(cornerRadius: cornerRadius))
    }
}
