import AppKit
import SwiftData
import SwiftUI

/// Step 1: Standard window + fullSizeContentView + transparent titlebar.
/// Testing whether fullSizeContentView breaks mouse events.
final class MainWindow: NSWindow {

    convenience init(modelContainer: ModelContainer) {
        self.init(
            contentRect: NSRect(x: 0, y: 0, width: 320, height: 440),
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
        minSize = NSSize(width: 280, height: 260)

        let controller = NSHostingController(
            rootView: ContentView()
                .modelContainer(modelContainer)
        )
        self.contentView = controller.view
    }

    override var canBecomeKey: Bool { true }

    /// Position the window near the current mouse cursor (offset right + down).
    func positionNearCursor() {
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) else {
            positionBelowMenuBar()
            return
        }
        let sf = screen.visibleFrame
        let wf = frame

        let offset: CGFloat = 20
        var x = mouse.x + offset
        var y = mouse.y - offset - wf.height

        // Clamp to screen.
        if x + wf.width > sf.maxX  { x = mouse.x - offset - wf.width }
        if y < sf.minY             { y = sf.minY + 8 }

        setFrameTopLeftPoint(NSPoint(x: x, y: y))
    }

    func positionBelowMenuBar() {
        guard let screen = NSScreen.main else { return }
        setFrameTopLeftPoint(NSPoint(
            x: screen.visibleFrame.midX - frame.width / 2,
            y: screen.visibleFrame.maxY - frame.height - 20
        ))
    }
}
