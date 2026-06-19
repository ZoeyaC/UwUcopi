import AppKit
import Carbon
import SwiftData

/// Registers a system-wide hotkey using Carbon `RegisterEventHotKey`,
/// which does **not** require Accessibility permission.
@MainActor
final class ShortcutManager: @unchecked Sendable {

    private var hotKeyRef: EventHotKeyRef?
    private var onTrigger: () -> Void
    private var modelContainer: ModelContainer

    private var currentKeyCode: UInt32 = 9      // V key
    private var currentModifiers: UInt32 = 0
    private var hotKeyID = EventHotKeyID(signature: 0x55_57_55_43, id: 1)  // "UWUC"

    init(modelContainer: ModelContainer, onTrigger: @escaping () -> Void) {
        self.modelContainer = modelContainer
        self.onTrigger = onTrigger
    }

    // MARK: - Lifecycle

    func start() {
        readSettings()
        registerHotKey()
        installEventHandler()
    }

    func stop() {
        unregisterHotKey()
    }

    func reload() {
        unregisterHotKey()
        readSettings()
        registerHotKey()
    }

    // MARK: - Settings

    private func readSettings() {
        let ctx = modelContainer.mainContext
        let fetch = FetchDescriptor<AppSettings>(
            predicate: #Predicate { $0.id == "singleton" }
        )
        if let s = try? ctx.fetch(fetch).first {
            currentKeyCode = UInt32(s.shortcutKeyCode)
            currentModifiers = carbonModifiers(from: s.shortcutModifierFlagsRaw)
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

    // MARK: - Register / Unregister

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

    // MARK: - Event Handler

    private func installEventHandler() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: OSType(kEventHotKeyPressed)
        )
        // Store self in a raw pointer to pass into the C callback.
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
}
