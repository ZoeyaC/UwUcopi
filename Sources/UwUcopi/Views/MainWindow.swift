import AppKit
import SwiftData
import SwiftUI

/// Step 1: Standard window + fullSizeContentView + transparent titlebar.
/// Testing whether fullSizeContentView breaks mouse events.
final class MainWindow: NSWindow {

    convenience init(modelContainer: ModelContainer, undoStore: UndoStore) {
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
        // Let the NSVisualEffectView .behindWindow blending mode
        // sample the desktop wallpaper for real-time backdrop blur.
        allowsConcurrentViewDrawing = true
        level = .floating
        collectionBehavior = [.moveToActiveSpace]
        minSize = NSSize(width: 300, height: 300)

        let controller = NSHostingController(
            rootView: ContentView()
                .modelContainer(modelContainer)
                .environment(undoStore)
        )
        self.contentView = controller.view
        self.identifier = NSUserInterfaceItemIdentifier("UwUcopiPopup")
    }

    override var canBecomeKey: Bool { true }

    /// Position the window near the text insertion point, falling back to mouse.
    func positionNearCursor() {
        if let point = textCursorPosition() {
            placeWindow(near: point)
        } else {
            placeWindow(near: NSEvent.mouseLocation)
        }
    }

    /// Try to get the text insertion point via Accessibility API.
    private func textCursorPosition() -> CGPoint? {
        let systemWide = AXUIElementCreateSystemWide()
        var app: CFTypeRef?
        guard AXUIElementCopyAttributeValue(systemWide, kAXFocusedApplicationAttribute as CFString, &app) == .success,
              let app = app else { return nil }

        var element: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app as! AXUIElement, kAXFocusedUIElementAttribute as CFString, &element) == .success,
              let element = element else { return nil }

        // Try to get selected text range → insertion point.
        var range: CFTypeRef?
        if AXUIElementCopyAttributeValue(element as! AXUIElement, kAXSelectedTextRangeAttribute as CFString, &range) == .success,
           let rangeValue = range {
            var rangeStruct = CFRange()
            if AXValueGetValue(rangeValue as! AXValue, .cfRange, &rangeStruct) {
                // Get the bounds of the range.
                var bounds: CFTypeRef?
                if AXUIElementCopyParameterizedAttributeValue(
                    element as! AXUIElement,
                    kAXBoundsForRangeParameterizedAttribute as CFString,
                    rangeValue as! AXValue,
                    &bounds
                ) == .success, let boundsValue = bounds {
                    var rect = CGRect.zero
                    var point = CGPoint.zero
                    if AXValueGetValue(boundsValue as! AXValue, .cgRect, &rect) {
                        point = CGPoint(x: rect.maxX, y: rect.minY)
                    } else if AXValueGetValue(boundsValue as! AXValue, .cgPoint, &point) {
                        // Point value
                    }
                    if point != .zero { return point }
                }
            }
        }

        // Fallback: use the element's position.
        var pos: CFTypeRef?
        if AXUIElementCopyAttributeValue(element as! AXUIElement, kAXPositionAttribute as CFString, &pos) == .success,
           let posValue = pos {
            var point = CGPoint.zero
            if AXValueGetValue(posValue as! AXValue, .cgPoint, &point), point != .zero {
                return point
            }
        }

        return nil
    }

    private func placeWindow(near point: CGPoint) {
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(point, $0.frame, false) }) else {
            positionBelowMenuBar()
            return
        }
        let sf = screen.visibleFrame
        let wf = frame

        let offset: CGFloat = 6
        var x = point.x + offset
        var y = point.y - offset - wf.height

        if x + wf.width > sf.maxX  { x = point.x - offset - wf.width }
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
