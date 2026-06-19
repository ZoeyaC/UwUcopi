import AppKit
import SwiftData
import SwiftUI

/// The single popup window that displays clipboard history.
final class MainWindow: NSWindow {

    convenience init(modelContainer: ModelContainer) {
        self.init(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 520),
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        // Identity
        identifier = NSUserInterfaceItemIdentifier("UwUcopiPopup")
        title = "UwUcopi"

        // Appearance
        titlebarAppearsTransparent = true
        isMovableByWindowBackground = true
        isReleasedWhenClosed = false
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        level = .normal
        collectionBehavior = [.moveToActiveSpace]
        animationBehavior = .documentWindow
        minSize = NSSize(width: 300, height: 300)

        // Embed SwiftUI content inside the default contentView with Auto Layout,
        // preserving the window's native responder chain.
        let rootView = ContentView()
            .glassBackground(cornerRadius: 16)
            .modelContainer(modelContainer)
            .padding(4)

        let hostingView = NSHostingView(rootView: rootView)
        hostingView.translatesAutoresizingMaskIntoConstraints = false

        // Keep the stock contentView — add hostingView as a subview filling it.
        guard let cv = contentView else { return }
        cv.addSubview(hostingView)

        NSLayoutConstraint.activate([
            hostingView.topAnchor.constraint(equalTo: cv.topAnchor),
            hostingView.bottomAnchor.constraint(equalTo: cv.bottomAnchor),
            hostingView.leadingAnchor.constraint(equalTo: cv.leadingAnchor),
            hostingView.trailingAnchor.constraint(equalTo: cv.trailingAnchor),
        ])
    }

    // MARK: - Key Window Override

    /// A titled, non-transient window can always become key.
    override var canBecomeKey: Bool { true }

    // MARK: - Positioning

    /// Centre the window horizontally below the menu bar.
    func positionBelowMenuBar() {
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.visibleFrame
        let windowFrame = frame

        let x = screenFrame.midX - windowFrame.width / 2
        let y = screenFrame.maxY - windowFrame.height - 20

        setFrameTopLeftPoint(NSPoint(x: x, y: y))
    }
}
