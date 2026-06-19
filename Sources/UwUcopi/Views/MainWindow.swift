import AppKit
import SwiftData
import SwiftUI

/// The single popup window that displays clipboard history.
final class MainWindow: NSWindow {

    private var hostingController: NSHostingController<AnyView>?

    convenience init(modelContainer: ModelContainer) {
        self.init(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 520),
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        identifier = NSUserInterfaceItemIdentifier("UwUcopiPopup")
        title = "UwUcopi"
        titlebarAppearsTransparent = true
        isReleasedWhenClosed = false
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        level = .normal
        collectionBehavior = [.moveToActiveSpace]
        animationBehavior = .documentWindow
        minSize = NSSize(width: 300, height: 300)

        let rootView = ContentView()
            .glassBackground(cornerRadius: 16)
            .modelContainer(modelContainer)
            .padding(4)

        // Use NSHostingController — the officially recommended way to embed
        // SwiftUI inside an AppKit window. It integrates properly with the
        // responder chain and the SwiftUI gesture system.
        let controller = NSHostingController(rootView: AnyView(rootView))
        self.hostingController = controller

        // Replace the window's contentView with the hosting controller's view.
        self.contentView = controller.view
    }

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
