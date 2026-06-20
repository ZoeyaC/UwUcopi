import AppKit
import Carbon
import SwiftData

/// Registers a system-wide hotkey.
/// - Standard modifiers (⌘⇧⌥⌃) → Carbon `RegisterEventHotKey` (no permission needed)
/// - Function / globe key (🌐)  → `NSEvent.addGlobalMonitorForEvents` (needs Accessibility)
@MainActor
final class ShortcutManager: @unchecked Sendable {

    private var hotKeyRef: EventHotKeyRef?
    private var globalMonitor: Any?
    private var onTrigger: () -> Void
    private var modelContainer: ModelContainer

    private var currentKeyCode: UInt32 = 9      // V key
    private var currentModifiers: UInt32 = 0
    private var currentNSEventModifiers: UInt = 0
    private var usesFunctionKey = false
    private var hotKeyID = EventHotKeyID(signature: 0x55_57_55_43, id: 1)  // "UWUC"

    init(modelContainer: ModelContainer, onTrigger: @escaping () -> Void) {
        self.modelContainer = modelContainer
        self.onTrigger = onTrigger
    }

    // MARK: - Lifecycle

    func start() {
        readSettings()
        activate()
    }

    func stop() {
        deactivate()
    }

    func reload() {
        deactivate()
        readSettings()
        activate()
    }

    // MARK: - Settings

    private func readSettings() {
        let ctx = modelContainer.mainContext
        let fetch = FetchDescriptor<AppSettings>(
            predicate: #Predicate { $0.id == "singleton" }
        )
        if let s = try? ctx.fetch(fetch).first {
            currentKeyCode = UInt32(s.shortcutKeyCode)
            currentNSEventModifiers = UInt(s.shortcutModifierFlagsRaw)
            let flags = NSEvent.ModifierFlags(rawValue: currentNSEventModifiers)
            usesFunctionKey = flags.contains(.function)
            if usesFunctionKey {
                // Carbon doesn't support the function modifier, so we'll use
                // the global event monitor path.
                currentModifiers = 0
            } else {
                currentModifiers = carbonModifiers(from: s.shortcutModifierFlagsRaw)
            }
        }
    }

    /// Convert stored NSEvent.ModifierFlags raw value → Carbon modifier constants.
    private func carbonModifiers(from raw: Int) -> UInt32 {
        let flags = NSEvent.ModifierFlags(rawValue: UInt(raw))
        var carbon: UInt32 = 0
        if flags.contains(.command) { carbon |= UInt32(cmdKey) }
        if flags.contains(.shift)   { carbon |= UInt32(shiftKey) }
        if flags.contains(.option)  { carbon |= UInt32(optionKey) }
        if flags.contains(.control) { carbon |= UInt32(controlKey) }
        return carbon
    }

    // MARK: - Activate / Deactivate

    private func activate() {
        if usesFunctionKey {
            activateGlobalMonitor()
        } else {
            guard currentModifiers != 0 else { return }
            registerHotKey()
            installEventHandler()
        }
    }

    private func deactivate() {
        unregisterHotKey()
        removeGlobalMonitor()
    }

    // MARK: - Carbon path (no permission needed)

    private func registerHotKey() {
        guard currentModifiers != 0 else { return }
        let status = RegisterEventHotKey(
            currentKeyCode,
            currentModifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
        if status != noErr {
            print("⚠️ RegisterEventHotKey failed: \(status)")
        }
    }

    private func unregisterHotKey() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
    }

    private func installEventHandler() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: OSType(kEventHotKeyPressed)
        )
        let selfPtr = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
        InstallEventHandler(
            GetApplicationEventTarget(),
            { (_, event, userData) -> OSStatus in
                guard let userData else { return -1 }
                let manager = Unmanaged<ShortcutManager>
                    .fromOpaque(userData)
                    .takeUnretainedValue()
                manager.onTrigger()
                return noErr
            },
            1,
            &eventType,
            selfPtr,
            nil
        )
    }

    // MARK: - Global monitor path (for function / globe key)

    private func activateGlobalMonitor() {
        let expectedModifiers = NSEvent.ModifierFlags(rawValue: currentNSEventModifiers)
        let keyCode = currentKeyCode

        // Global monitor catches events in *other* apps.
        // Requires Accessibility permission in System Settings.
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard event.keyCode == keyCode else { return }
            // Match modifier flags including function.
            let relevant = event.modifierFlags.intersection([.command, .shift, .option, .control, .function])
            guard relevant == expectedModifiers.intersection([.command, .shift, .option, .control, .function]) else { return }
            self?.onTrigger()
        }
    }

    private func removeGlobalMonitor() {
        if let m = globalMonitor {
            NSEvent.removeMonitor(m)
            globalMonitor = nil
        }
    }
}
