import SwiftUI

/// Card shatter: 64 tiny hearts arranged in the card's rectangular shape
/// burst outward from their original positions.
struct CardShatter: View {
    let isActive: Bool
    let onComplete: () -> Void

    @State private var fragments: [HeartFragment] = []
    @State private var phase: ShatterPhase = .idle

    private let palette: [Color] = [
        Color(red: 1.0, green: 0.45, blue: 0.55),
        Color(red: 1.0, green: 0.55, blue: 0.65),
        Color(red: 1.0, green: 0.70, blue: 0.78),
        Color.white,
        Color.white.opacity(0.8),
        Color(red: 1.0, green: 0.82, blue: 0.86),
        Color(red: 1.0, green: 0.60, blue: 0.70),
        Color.white.opacity(0.9),
    ]

    var body: some View {
        ZStack {
            if phase != .idle {
                ForEach(fragments) { frag in
                    HeartIcon(sampleCount: 12)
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
        fragments = []

        /// Card-shaped grid: 8 columns × 8 rows = 64 hearts.
        let cols = 8
        let rows = 8
        let cardW: CGFloat = 280
        let cardH: CGFloat = 50
        let cellW = cardW / CGFloat(cols)
        let cellH = cardH / CGFloat(rows)

        for r in 0..<rows {
            for c in 0..<cols {
                // Position within the card rectangle.
                let ox = (CGFloat(c) - CGFloat(cols - 1) / 2) * cellW
                let oy = (CGFloat(r) - CGFloat(rows - 1) / 2) * cellH
                // Slight jitter so it feels organic.
                let jx = CGFloat.random(in: -cellW * 0.4...cellW * 0.4)
                let jy = CGFloat.random(in: -cellH * 0.4...cellH * 0.4)
                fragments.append(HeartFragment(
                    x: ox + jx,
                    y: oy + jy,
                    size: CGFloat.random(in: 6...10),
                    color: palette.randomElement()!,
                    rotation: 0,
                    scale: 1,
                    opacity: 1
                ))
            }
        }

        phase = .burst

        // Scatter outward — each heart flies in its own direction from its grid position.
        withAnimation(.easeOut(duration: 0.4)) {
            for i in fragments.indices {
                let angle = atan2(fragments[i].y, fragments[i].x)  // fly away from center
                let angleJitter = Double.random(in: -0.3...0.3)
                let dist = CGFloat.random(in: 60...140)
                fragments[i].x += cos(angle + angleJitter) * dist
                fragments[i].y += sin(angle + angleJitter) * dist
                fragments[i].rotation = Double.random(in: -120...120)
                fragments[i].scale = CGFloat.random(in: 0.4...1.4)
            }
        }

        // Fade out — dissolve into air, drift slightly further.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
            withAnimation(.easeOut(duration: 0.25)) {
                for i in fragments.indices {
                    fragments[i].opacity = 0
                    // Gentle continued drift — no shrink.
                    fragments[i].x *= 1.15
                    fragments[i].y *= 1.15
                }
            }
        }

        // Cleanup.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.48) {
            phase = .idle
            fragments = []
            onComplete()
        }
    }
}

private enum ShatterPhase {
    case idle, burst
}

private struct HeartFragment: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    let size: CGFloat
    let color: Color
    var rotation: Double
    var scale: CGFloat
    var opacity: Double
}
