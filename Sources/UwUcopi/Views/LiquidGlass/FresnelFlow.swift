import SwiftUI

/// A gentle, slowly-moving Fresnel highlight that sweeps across the
/// glass surface — the "liquid" in Liquid Glass.
/// A 12-second rotating angular gradient + a soft top-left glint
/// create the illusion of light flowing across a curved glass surface.
struct FresnelFlow: ViewModifier {

    let cornerRadius: CGFloat

    @State private var phase: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .overlay {
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height

                    // Sweeping Fresnel highlight
                    AngularGradient(
                        stops: [
                            .init(color: .white.opacity(0.06), location: 0.0),
                            .init(color: .clear,               location: 0.15),
                            .init(color: .clear,               location: 0.85),
                            .init(color: .white.opacity(0.06), location: 1.0),
                        ],
                        center: .topLeading,
                        angle: .degrees(135 + phase)
                    )
                    .mask(
                        RoundedRectangle(cornerRadius: cornerRadius)
                    )
                    // Soft top-left glint — like light catching curved glass
                    .overlay(alignment: .topLeading) {
                        Ellipse()
                            .fill(.white.opacity(0.05))
                            .frame(width: w * 0.55, height: h * 0.35)
                            .blur(radius: 20)
                            .offset(x: -w * 0.08, y: -h * 0.05)
                    }
                }
                .allowsHitTesting(false)
            }
            .onAppear {
                withAnimation(
                    .linear(duration: 12)
                    .repeatForever(autoreverses: false)
                ) {
                    phase = 360
                }
            }
    }
}

extension View {
    func fresnelFlow(cornerRadius: CGFloat = 16) -> some View {
        modifier(FresnelFlow(cornerRadius: cornerRadius))
    }
}
