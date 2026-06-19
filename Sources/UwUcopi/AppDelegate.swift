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
        popupWindow?.orderOut(nil)
        if let app = previousApp {
            previousApp = nil
            // Activate and paste after a short delay for the app switch.
            app.activate()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                // Verify the right app is frontmost before pasting.
                if NSWorkspace.shared.frontmostApplication?.bundleIdentifier == app.bundleIdentifier {
                    self.simulatePaste()
                } else {
                    // Retry once.
                    app.activate()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        self.simulatePaste()
                    }
                }
            }
        }
        isHidingPopup = false
    }

    private func simulatePaste() {
        guard AXIsProcessTrusted() else { return }
        // CGEvent with hidSystemState works when Accessibility is granted.
        let src = CGEventSource(stateID: .hidSystemState)
        guard let vDown = CGEvent(keyboardEventSource: src, virtualKey: 0x09, keyDown: true),
              let vUp   = CGEvent(keyboardEventSource: src, virtualKey: 0x09, keyDown: false) else { return }
        vDown.flags = .maskCommand
        vUp.flags   = .maskCommand
        vDown.post(tap: .cghidEventTap)
        vUp.post(tap: .cghidEventTap)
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
