import AppKit
import SwiftData
import SwiftUI

/// Step 1: Standard window + fullSizeContentView + transparent titlebar.
/// Testing whether fullSizeContentView breaks mouse events.
final class MainWindow: NSWindow {

    convenience init(modelContainer: ModelContainer) {
        self.init(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 520),
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        title = "UwUcopi"
        titlebarAppearsTransparent = true
        isReleasedWhenClosed = false
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        level = .floating
        collectionBehavior = [.moveToActiveSpace]
        minSize = NSSize(width: 300, height: 300)

        let controller = NSHostingController(
            rootView: ContentView()
                .modelContainer(modelContainer)
        )
        self.contentView = controller.view
    }

    override var canBecomeKey: Bool { true }

    func positionBelowMenuBar() {
        guard let screen = NSScreen.main else { return }
        setFrameTopLeftPoint(NSPoint(
            x: screen.visibleFrame.midX - frame.width / 2,
            y: screen.visibleFrame.maxY - frame.height - 20
        ))
    }
}
