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
        collectionBehavior = [.transient, .ignoresCycle]
        animationBehavior = .documentWindow

        // Minimum size
        minSize = NSSize(width: 300, height: 300)

        // SwiftUI content wrapped with glass styling
        let rootView = ContentView()
            .glassBackground(cornerRadius: 16)
            .modelContainer(modelContainer)
            .padding(4) // so the glass edge isn't clipped by window corners

        let hostingView = NSHostingView(rootView: rootView)
        // Fill the window's content area
        let contentRect = self.contentRect(forFrameRect: self.frame)
        hostingView.frame = NSRect(origin: .zero, size: contentRect.size)
        hostingView.autoresizingMask = [.width, .height]

        // Replace the default content view
        self.contentView = hostingView
    }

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
