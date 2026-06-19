import SwiftUI

/// An iMessage-style particle burst animation for card deletion.
struct PoofEffect: View {
    let isActive: Bool
    let onComplete: () -> Void

    @State private var particles: [Particle] = []
    @State private var show = false

    private let colors: [Color] = [
        Color(red: 1.0, green: 0.45, blue: 0.55),
        Color(red: 1.0, green: 0.60, blue: 0.70),
        Color(red: 1.0, green: 0.75, blue: 0.80),
        .white.opacity(0.8),
        .white.opacity(0.5),
        Color(red: 0.95, green: 0.85, blue: 0.88),
    ]

    var body: some View {
        ZStack {
            if show {
                ForEach(particles) { p in
                    Circle()
                        .fill(p.color)
                        .frame(width: p.size, height: p.size)
                        .scaleEffect(p.phase == .burst ? p.scale : 0)
                        .offset(x: p.x, y: p.y)
                        .opacity(p.phase == .burst ? 1 : 0)
                        .blur(radius: p.phase == .fade ? 2 : 0)
                        .animation(
                            .spring(response: 0.35, dampingFraction: 0.6),
                            value: p.phase
                        )
                }
            }
        }
        .onChange(of: isActive) { _, active in
            guard active else { return }
            trigger()
        }
    }

    private func trigger() {
        show = true
        particles = (0..<16).map { i in
            let angle = Double(i) / 16.0 * 2.0 * .pi + Double.random(in: -0.2...0.2)
            let distance = CGFloat.random(in: 30...70)
            return Particle(
                x: cos(angle) * distance * 0.3,
                y: sin(angle) * distance * 0.3,
                size: CGFloat.random(in: 4...9),
                color: colors.randomElement()!,
                scale: 1.0,
                phase: .burst
            )
        }

        // Phase 1: burst outward
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            for i in particles.indices {
                let angle = Double(i) / Double(particles.count) * 2.0 * .pi
                let distance = CGFloat.random(in: 50...100)
                particles[i].x = cos(angle) * distance
                particles[i].y = sin(angle) * distance
                particles[i].scale = CGFloat.random(in: 1.5...3.0)
            }
        }

        // Phase 2: fade + shrink
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            for i in particles.indices {
                particles[i].phase = .fade
                particles[i].scale = 0.01
            }
        }

        // Done
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            show = false
            particles = []
            onComplete()
        }
    }
}

// MARK: - Particle Model

private struct Particle: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    let size: CGFloat
    let color: Color
    var scale: CGFloat
    var phase: Phase

    enum Phase {
        case burst
        case fade
    }
}
