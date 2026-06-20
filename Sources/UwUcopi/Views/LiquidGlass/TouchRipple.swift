import SwiftUI

/// Expanding ripple at the click location — the tactile "liquid" response
/// to interaction. Listens for `.liquidGlassRipple` notifications carrying
/// the touch point, then spawns an expanding, fading ring.
struct TouchRipple: ViewModifier {

    @State private var ripples: [RippleData] = []

    func body(content: Content) -> some View {
        content
            .overlay {
                GeometryReader { geo in
                    ZStack {
                        ForEach(ripples) { ripple in
                            Circle()
                                .stroke(.white.opacity(0.15), lineWidth: 1.5)
                                .frame(width: ripple.radius * 2, height: ripple.radius * 2)
                                .position(ripple.origin)
                                .opacity(ripple.opacity)
                                .blur(radius: ripple.radius * 0.25)
                        }
                    }
                    .allowsHitTesting(false)
                    .onReceive(
                        NotificationCenter.default.publisher(for: .liquidGlassRipple)
                    ) { note in
                        guard let pt = note.object as? CGPoint else { return }
                        addRipple(at: pt)
                    }
                }
                .allowsHitTesting(false)
            }
    }

    private func addRipple(at point: CGPoint) {
        var ripple = RippleData(origin: point)
        ripples.append(ripple)
        withAnimation(.easeOut(duration: 1.0)) {
            ripples[ripples.count - 1].radius = 60
            ripples[ripples.count - 1].opacity = 0
        }
        // Clean up after animation completes.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            ripples.removeAll { $0.id == ripple.id }
        }
    }
}

private struct RippleData: Identifiable {
    let id = UUID()
    let origin: CGPoint
    var radius: CGFloat = 4
    var opacity: CGFloat = 1
}

extension Notification.Name {
    static let liquidGlassRipple = Notification.Name("liquidGlassRipple")
}

extension View {
    func touchRipple() -> some View {
        modifier(TouchRipple())
    }
}
