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

        // Activate the target app FIRST, then paste, then hide our window.
        app.activate()

        // Poll until the target app is frontmost, then paste.
        func tryPaste() {
            if NSWorkspace.shared.frontmostApplication?.bundleIdentifier == app.bundleIdentifier {
                // Target app is now frontmost — paste into it.
                self.simulatePaste()
                // Hide our window after a brief moment.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    self.popupWindow?.orderOut(nil)
                    self.isHidingPopup = false
                }
            } else {
                // Not yet active — retry.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    tryPaste()
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            tryPaste()
        }
    }

    private func simulatePaste() {
        guard AXIsProcessTrusted() else { return }
        guard let text = NSPasteboard.general.string(forType: .string) else { return }

        // Get the focused element from the frontmost app.
        let systemWide = AXUIElementCreateSystemWide()
        var app: CFTypeRef?
        guard AXUIElementCopyAttributeValue(systemWide, kAXFocusedApplicationAttribute as CFString, &app) == .success,
              let appElem = app else { return }

        var elem: CFTypeRef?
        guard AXUIElementCopyAttributeValue(appElem as! AXUIElement, kAXFocusedUIElementAttribute as CFString, &elem) == .success,
              let focusedElem = elem else { return }

        let axElem = focusedElem as! AXUIElement

        // Get role to see if it's a text field.
        var role: CFTypeRef?
        AXUIElementCopyAttributeValue(axElem, kAXRoleAttribute as CFString, &role)
        let roleStr = (role as? String) ?? ""

        if roleStr == "AXTextField" || roleStr == "AXTextArea" {
            // Get current value and selected range.
            var currentValue: CFTypeRef?
            AXUIElementCopyAttributeValue(axElem, kAXValueAttribute as CFString, &currentValue)
            let oldText = (currentValue as? String) ?? ""

            var selectedRange: CFTypeRef?
            AXUIElementCopyAttributeValue(axElem, kAXSelectedTextRangeAttribute as CFString, &selectedRange)

            var range = CFRange(location: oldText.utf16.count, length: 0) // default: append at end
            if let rangeVal = selectedRange {
                AXValueGetValue(rangeVal as! AXValue, .cfRange, &range)
            }

            // Insert clipboard text at cursor, replacing any selection.
            let nsOld = oldText as NSString
            let newText: String
            if range.location <= nsOld.length {
                newText = nsOld.replacingCharacters(in: NSRange(location: range.location, length: range.length), with: text)
            } else {
                newText = oldText + text
            }

            AXUIElementSetAttributeValue(axElem, kAXValueAttribute as CFString, newText as CFTypeRef)

            // Move cursor to after the inserted text.
            var newRange = CFRange(location: range.location + text.utf16.count, length: 0)
            if let rangeVal = AXValueCreate(.cfRange, &newRange) {
                AXUIElementSetAttributeValue(axElem, kAXSelectedTextRangeAttribute as CFString, rangeVal)
            }
        }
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
