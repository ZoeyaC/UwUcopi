import AppKit
import SwiftData

/// Registers a global + local keyboard shortcut that fires a callback.
/// Supports re-registration when the shortcut changes.
@MainActor
final class ShortcutManager: @unchecked Sendable {

    private var localMonitor: Any?
    private var globalMonitor: Any?
    private var onTrigger: () -> Void
    private var modelContainer: ModelContainer

    private var currentKeyEquivalent: String = "v"
    private var currentModifierFlags: UInt = 1_048_840  // cmd+shift

    init(modelContainer: ModelContainer, onTrigger: @escaping () -> Void) {
        self.modelContainer = modelContainer
        self.onTrigger = onTrigger
    }

    // MARK: - Lifecycle

    func start() {
        readSettings()
        registerMonitors()
    }

    func stop() {
        removeMonitors()
    }

    /// Call this after the user changes the shortcut in Settings.
    func reload() {
        removeMonitors()
        readSettings()
        registerMonitors()
    }

    // MARK: - Settings

    private func readSettings() {
        let ctx = modelContainer.mainContext
        let fetch = FetchDescriptor<AppSettings>(
            predicate: #Predicate { $0.id == "singleton" }
        )
        if let settings = try? ctx.fetch(fetch).first {
            currentKeyEquivalent = settings.shortcutKeyEquivalent
            currentModifierFlags = UInt(settings.shortcutModifierFlagsRaw)
        }
    }

    // MARK: - Monitors

    private func registerMonitors() {
        let requiredFlags = NSEvent.ModifierFlags(rawValue: currentModifierFlags)

        // Global: fires when UwUcopi is in the background.
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleEvent(event, requiredFlags: requiredFlags)
        }

        // Local: fires when UwUcopi is the active app.
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleEvent(event, requiredFlags: requiredFlags)
            return event  // allow the event to propagate
        }
    }

    private func removeMonitors() {
        if let m = globalMonitor { NSEvent.removeMonitor(m) }
        if let m = localMonitor { NSEvent.removeMonitor(m) }
        globalMonitor = nil
        localMonitor = nil
    }

    private func handleEvent(_ event: NSEvent, requiredFlags: NSEvent.ModifierFlags) {
        let currentFlags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        guard currentFlags == requiredFlags else { return }

        let key = event.charactersIgnoringModifiers?.lowercased()
        guard key == currentKeyEquivalent.lowercased() else { return }

        onTrigger()
    }
}
