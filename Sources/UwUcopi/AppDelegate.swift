import AppKit
import SwiftData
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem!
    private var popupWindow: MainWindow?
    private var clipboardMonitor: ClipboardMonitor?
    private var shortcutManager: ShortcutManager?

    /// The shared SwiftData container — created once at launch.
    private(set) var modelContainer: ModelContainer!

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupModelContainer()
        setupClipboardMonitor()
        setupShortcutManager()
        setupStatusItem()
        checkAccessibilityPermission()

        #if DEBUG
        print("💖 UwUcopi launched — store: \(DataMigrationService.storeURL.path())")
        #endif
    }

    // MARK: - Model Container

    private func setupModelContainer() {
        do {
            modelContainer = try DataMigrationService.makeContainer()
        } catch {
            fatalError("❌ Failed to create ModelContainer: \(error)")
        }
    }

    // MARK: - Clipboard Monitor

    private func setupClipboardMonitor() {
        let monitor = ClipboardMonitor(modelContainer: modelContainer)
        clipboardMonitor = monitor
        monitor.start()
    }

    private func stopClipboardMonitor() {
        clipboardMonitor?.stop()
    }

    // MARK: - Shortcut Manager

    private func setupShortcutManager() {
        shortcutManager = ShortcutManager(modelContainer: modelContainer) { [weak self] in
            self?.togglePopupWindow()
        }
        shortcutManager?.start()

        // Listen for shortcut changes from SettingsView.
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(shortcutDidChange),
            name: .shortcutDidChange,
            object: nil
        )

        // Listen for hide requests (click outside, close button).
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(hidePopup),
            name: .hidePopupWindow,
            object: nil
        )

        // Listen for paste-and-hide (card selected).
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(pasteAndHideHandler),
            name: .pasteAndHide,
            object: nil
        )
    }

    @objc private func pasteAndHideHandler() {
        hideAndPaste()
    }

    private var previousApp: NSRunningApplication?
    private var isHidingPopup = false

    private func checkAccessibilityPermission() {
        if !AXIsProcessTrusted() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                let alert = NSAlert()
                alert.messageText = "Accessibility Permission Recommended"
                alert.informativeText = """
                UwUcopi works best with Accessibility permission enabled.

                With permission: auto-paste after selecting a card, and window positioning at text cursor.

                Without permission: you'll need to manually Cmd+V after selecting a card.

                Open System Settings → Privacy & Security → Accessibility to enable UwUcopi.
                """
                alert.addButton(withTitle: "Open System Settings")
                alert.addButton(withTitle: "Later")
                if alert.runModal() == .alertFirstButtonReturn {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                }
            }
        }
    }

    @objc private func hidePopup() {
        guard !isHidingPopup else { return }
        isHidingPopup = true
        popupWindow?.orderOut(nil)
        // Return focus to the previously active app.
        if let app = previousApp {
            app.activate()
            previousApp = nil
        }
        isHidingPopup = false
    }

    /// Hide the window AND paste into the previous app.
    func hideAndPaste() {
        guard !isHidingPopup else { return }
        isHidingPopup = true
        guard let app = previousApp else {
            popupWindow?.orderOut(nil)
            isHidingPopup = false
            return
        }
        previousApp = nil
        popupWindow?.orderOut(nil)

        // Activate the target app so cursor returns to its input field.
        app.activate()

        // Wait for activation, then paste.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.postPaste()
            self.isHidingPopup = false
        }
    }

    /// Trigger Paste via Accessibility API — works regardless of keyboard remapping.
    private func postPaste() {
        guard AXIsProcessTrusted() else { return }
        guard let target = NSWorkspace.shared.frontmostApplication else { return }

        let appElem = AXUIElementCreateApplication(target.processIdentifier)

        // Get the menu bar.
        var menuBar: CFTypeRef?
        guard AXUIElementCopyAttributeValue(appElem, kAXMenuBarAttribute as CFString, &menuBar) == .success,
              let bar = menuBar else { return }

        // Find Edit menu → Paste menu item.
        let editItem = findMenuItem(in: bar as! AXUIElement, named: "Edit")
        guard let editMenu = editItem else { return }

        // Open the Edit menu to find Paste.
        var children: CFTypeRef?
        guard AXUIElementCopyAttributeValue(editMenu, kAXChildrenAttribute as CFString, &children) == .success,
              let kids = children as? [AXUIElement] else { return }

        for child in kids {
            var title: CFTypeRef?
            AXUIElementCopyAttributeValue(child, kAXTitleAttribute as CFString, &title)
            if let t = title as? String, t.lowercased().contains("paste") {
                // Found Paste — click it.
                AXUIElementPerformAction(child, kAXPressAction as CFString)
                return
            }
            // Check for submenus (e.g., Paste and Match Style).
            var subChildren: CFTypeRef?
            AXUIElementCopyAttributeValue(child, kAXChildrenAttribute as CFString, &subChildren)
            if let subs = subChildren as? [AXUIElement] {
                for sub in subs {
                    var subTitle: CFTypeRef?
                    AXUIElementCopyAttributeValue(sub, kAXTitleAttribute as CFString, &subTitle)
                    if let st = subTitle as? String, st.lowercased() == "paste" {
                        AXUIElementPerformAction(sub, kAXPressAction as CFString)
                        return
                    }
                }
            }
        }
    }

    /// Find a menu item by name (e.g. "Edit") in the menu bar.
    private func findMenuItem(in menuBar: AXUIElement, named name: String) -> AXUIElement? {
        var children: CFTypeRef?
        guard AXUIElementCopyAttributeValue(menuBar, kAXChildrenAttribute as CFString, &children) == .success,
              let kids = children as? [AXUIElement] else { return nil }
        for child in kids {
            var title: CFTypeRef?
            AXUIElementCopyAttributeValue(child, kAXTitleAttribute as CFString, &title)
            if let t = title as? String, t == name {
                return child
            }
        }
        return nil
    }

    @objc private func shortcutDidChange() {
        shortcutManager?.reload()
    }

    // MARK: - Status Bar Item

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.image = HeartIcon.templateImage(size: 18, strokeWidth: 1.8)
            button.imagePosition = .imageOnly
            button.action = #selector(statusBarButtonClicked)
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
    }

    @objc private func statusBarButtonClicked() {
        let event = NSApp.currentEvent

        if event?.type == .rightMouseUp {
            showContextMenu()
        } else {
            togglePopupWindow()
        }
    }

    // MARK: - Popup Window

    private func togglePopupWindow() {
        if let window = popupWindow, window.isVisible {
            hidePopup()
            return
        }

        // Remember the current app so we can return focus later.
        previousApp = NSWorkspace.shared.frontmostApplication

        if popupWindow == nil {
            let window = MainWindow(modelContainer: modelContainer)
            window.delegate = self
            popupWindow = window
        }

        popupWindow?.positionNearCursor()
        popupWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: - Context Menu

    private func showContextMenu() {
        let menu = NSMenu()
        menu.addItem(
            NSMenuItem(
                title: "Quit UwUcopi",
                action: #selector(quitApp),
                keyEquivalent: "q"
            )
        )
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    // MARK: - Lifecycle

    func applicationWillTerminate(_ notification: Notification) {
        stopClipboardMonitor()
        shortcutManager?.stop()
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}

// MARK: - Notifications

extension Notification.Name {
    static let shortcutDidChange = Notification.Name("shortcutDidChange")
    static let hidePopupWindow = Notification.Name("hidePopupWindow")
    static let pasteAndHide = Notification.Name("pasteAndHide")
}

// MARK: - NSWindowDelegate

extension AppDelegate: NSWindowDelegate {
    func windowDidResignKey(_ notification: Notification) {
        hidePopup()
    }
}
