import SwiftUI

/// Card-shatter effect: the card breaks into small glass-like fragments
/// that scatter outward. After the animation, the card space collapses
/// and the cards below slide up via SwiftUI layout animation.
struct CardShatter: View {
    let isActive: Bool
    let onComplete: () -> Void

    @State private var fragments: [Fragment] = []
    @State private var phase: ShatterPhase = .idle

    // Glass-card fragment colors
    private let palette: [Color] = [
        Color(red: 1.0, green: 0.82, blue: 0.86).opacity(0.6),
        Color.white.opacity(0.7),
        Color.white.opacity(0.5),
        Color(red: 1.0, green: 0.88, blue: 0.90).opacity(0.5),
        Color.white.opacity(0.3),
        Color(red: 1.0, green: 0.78, blue: 0.84).opacity(0.4),
    ]

    var body: some View {
        ZStack {
            if phase != .idle {
                ForEach(fragments) { frag in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(frag.color)
                        .frame(width: frag.size, height: frag.size)
                        .rotationEffect(.degrees(frag.rotation))
                        .offset(x: frag.x, y: frag.y)
                        .opacity(frag.opacity)
                        .scaleEffect(frag.scale)
                }
            }
        }
        .onChange(of: isActive) { _, active in
            guard active else { return }
            shatter()
        }
    }

    private func shatter() {
        // Generate fragments from the card area.
        fragments = []
        let cols = 8
        let rows = 4
        let baseSize: CGFloat = 12

        for r in 0..<rows {
            for c in 0..<cols {
                let cx = (CGFloat(c) - CGFloat(cols - 1) / 2) * baseSize
                let cy = (CGFloat(r) - CGFloat(rows - 1) / 2) * baseSize
                fragments.append(Fragment(
                    x: cx,
                    y: cy,
                    size: CGFloat.random(in: 8...14),
                    color: palette.randomElement()!,
                    rotation: 0,
                    scale: 1,
                    opacity: 1
                ))
            }
        }

        phase = .burst

        // Immediately scatter fragments outward.
        withAnimation(.easeOut(duration: 0.35)) {
            for i in fragments.indices {
                let angle = Double.random(in: 0...(2 * .pi))
                let dist = CGFloat.random(in: 50...120)
                fragments[i].x = cos(angle) * dist
                fragments[i].y = sin(angle) * dist - 10  // slight upward bias
                fragments[i].rotation = Double.random(in: -90...90)
                fragments[i].scale = CGFloat.random(in: 0.3...1.2)
            }
        }

        // Quick fade-out and cleanup.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
            withAnimation(.easeOut(duration: 0.15)) {
                for i in fragments.indices {
                    fragments[i].opacity = 0
                }
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
            phase = .idle
            fragments = []
            onComplete()
        }
    }
}

private enum ShatterPhase {
    case idle, burst
}

private struct Fragment: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    let size: CGFloat
    let color: Color
    var rotation: Double
    var scale: CGFloat
    var opacity: Double
}
