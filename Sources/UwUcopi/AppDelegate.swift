import AppKit
import SwiftData
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem!
    private var popupWindow: MainWindow?
    private var clipboardMonitor: ClipboardMonitor?
    private var shortcutManager: ShortcutManager?
    private var autoDeleteService: AutoDeleteService?
    private var commandZMonitor: Any?
    private let undoStore = UndoStore()

    /// The shared SwiftData container — created once at launch.
    private(set) var modelContainer: ModelContainer!

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupModelContainer()
        insertWelcomeCardsIfNeeded()
        setupClipboardMonitor()
        setupShortcutManager()
        setupAutoDeleteService()
        setupCommandZMonitor()
        setupMainMenu()
        setupStatusItem()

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

    // MARK: - Welcome Cards (first launch)

    private func insertWelcomeCardsIfNeeded() {
        let ctx = modelContainer.mainContext
        let fetch = FetchDescriptor<AppSettings>(predicate: #Predicate { $0.id == "singleton" })
        guard let settings = try? ctx.fetch(fetch).first,
              !settings.hasLaunchedBefore else { return }

        settings.hasLaunchedBefore = true

        let cards: [(String, Date)] = [
            ("🎀 欢迎使用 UwUcopi V 0.1.0", Date()),
            ("⌨️ 快捷键 · 按下 Cmd+Shift+V (可自定义) 呼出此窗口", Date().addingTimeInterval(-1)),
            ("📌 置顶卡片 · 右键 Pin to Top，卡片将固定在列表顶部且永不过期", Date().addingTimeInterval(-2)),
            ("📁 文件夹 · 点击左上角爱心打开侧栏，拖拽卡片放入文件夹收藏", Date().addingTimeInterval(-3)),
            ("✏️ 编辑卡片 · 点击右上角图钉将窗口固定后，双击卡片即可编辑内容", Date().addingTimeInterval(-4)),
            ("🔍 搜索 · 上方搜索框实时过滤，输入关键词即可找到历史记录", Date().addingTimeInterval(-5)),
            ("🗑️ 自动清理 · 设置中可配置文字/图片保留天数，置顶和收藏内容永久保留", Date().addingTimeInterval(-6)),
            ("💖 感谢使用 · 愿 UwUcopi 成为你最好的剪贴板小伙伴 (◕ᴗ◕✿)", Date().addingTimeInterval(-7)),
        ]

        for (text, date) in cards {
            let item = ClipItem(
                contentType: .text,
                textContent: text,
                createdAt: date,
                lastCopiedAt: date
            )
            ctx.insert(item)
        }
        try? ctx.save()

        #if DEBUG
        print("🎀 Welcome cards inserted for first launch")
        #endif
    }

    // MARK: - Auto-Delete Service

    private func setupAutoDeleteService() {
        let service = AutoDeleteService(modelContainer: modelContainer)
        autoDeleteService = service
        service.start()

        // Trigger an immediate cleanup when the user changes retention days.
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onSettingsChanged),
            name: .settingsDidChange,
            object: nil
        )
    }

    @objc private func onSettingsChanged() {
        autoDeleteService?.cleanupNow()
    }

    private func stopAutoDeleteService() {
        autoDeleteService?.stop()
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
    private var lastToggleTime: Date = .distantPast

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

    /// Post Cmd+V without needing Accessibility.
    /// Uses nil source + session event tap to bypass HID modifier remapping.
    private func postPaste() {
        let v = CGKeyCode(9) // kVK_ANSI_V
        let down = CGEvent(keyboardEventSource: nil, virtualKey: v, keyDown: true)
        let up   = CGEvent(keyboardEventSource: nil, virtualKey: v, keyDown: false)
        down?.flags = .maskCommand
        up?.flags   = .maskCommand
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }

    @objc private func shortcutDidChange() {
        shortcutManager?.reload()
    }

    // MARK: - Main Menu (enables standard keyboard shortcuts in sheets/editors)

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        // App menu
        let appItem = NSMenuItem()
        appItem.submenu = NSMenu()
        appItem.submenu?.addItem(
            NSMenuItem(title: "Quit UwUcopi", action: #selector(quitApp), keyEquivalent: "q")
        )
        mainMenu.addItem(appItem)

        // Edit menu — enables Cmd+C/V/X/A/Z etc. in TextEditor fields
        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(NSMenuItem(title: "Undo",  action: Selector(("undo:")),  keyEquivalent: "z"))
        editMenu.addItem(NSMenuItem(title: "Redo",  action: Selector(("redo:")),  keyEquivalent: "Z"))
        editMenu.addItem(.separator())
        editMenu.addItem(NSMenuItem(title: "Cut",   action: Selector(("cut:")),   keyEquivalent: "x"))
        editMenu.addItem(NSMenuItem(title: "Copy",  action: Selector(("copy:")),  keyEquivalent: "c"))
        editMenu.addItem(NSMenuItem(title: "Paste", action: Selector(("paste:")), keyEquivalent: "v"))
        editMenu.addItem(NSMenuItem(title: "Select All", action: Selector(("selectAll:")), keyEquivalent: "a"))
        editItem.submenu = editMenu
        mainMenu.addItem(editItem)

        NSApp.mainMenu = mainMenu
    }

    // MARK: - Command+Z Undo Monitor

    private func setupCommandZMonitor() {
        commandZMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.modifierFlags.contains(.command),
               event.keyCode == 6 { // kVK_ANSI_Z
                guard let self,
                      self.undoStore.canUndo else { return event }
                // Let other windows (editor sheet, etc.) handle Cmd+Z first.
                if let keyWin = NSApp.keyWindow, keyWin !== self.popupWindow {
                    return event
                }
                NotificationCenter.default.post(name: .undoLastAction, object: nil)
                return nil
            }
            return event
        }
    }

    private func stopCommandZMonitor() {
        if let m = commandZMonitor { NSEvent.removeMonitor(m) }
        commandZMonitor = nil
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
        // Debounce: ignore toggles within 0.4s to prevent double-fire from
        // key-repeat or simultaneous Carbon + global-monitor triggers.
        let now = Date()
        guard now.timeIntervalSince(lastToggleTime) > 0.4 else { return }
        lastToggleTime = now

        if let window = popupWindow, window.isVisible {
            hidePopup()
            return
        }

        // Remember the current app so we can return focus later.
        previousApp = NSWorkspace.shared.frontmostApplication

        if popupWindow == nil {
            let window = MainWindow(modelContainer: modelContainer, undoStore: undoStore)
            window.delegate = self
            popupWindow = window
        }

        popupWindow?.positionNearCursor()
        popupWindow?.alphaValue = 0
        popupWindow?.makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.15
            popupWindow?.animator().alphaValue = 1
        }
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
        stopAutoDeleteService()
        stopCommandZMonitor()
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
    static let undoLastAction = Notification.Name("undoLastAction")
    static let settingsDidChange = Notification.Name("settingsDidChange")
}

// MARK: - NSWindowDelegate

extension AppDelegate: NSWindowDelegate {
    func windowDidResignKey(_ notification: Notification) {
        // If a sheet or alert is attached, don't hide.
        if let sheets = popupWindow?.sheets, !sheets.isEmpty { return }

        // If another of our own windows became key (e.g. SwiftUI sheet/alert), don't hide.
        if let keyWindow = NSApp.keyWindow,
           keyWindow !== popupWindow {
            return
        }

        // If window pin (always-on-top) is active, don't hide.
        if isWindowPinned() { return }

        hidePopup()
    }

    private func isWindowPinned() -> Bool {
        let ctx = modelContainer.mainContext
        let fetch = FetchDescriptor<AppSettings>(
            predicate: #Predicate { $0.id == "singleton" }
        )
        return (try? ctx.fetch(fetch).first?.windowAlwaysOnTop) ?? false
    }
}
