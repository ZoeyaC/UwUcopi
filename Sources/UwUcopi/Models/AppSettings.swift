import Foundation
import SwiftData

/// Singleton settings record — always fetch with `id == "singleton"`.
@Model
final class AppSettings {

    @Attribute(.unique) var id: String

    // MARK: - Retention (days)

    /// 0 = never auto-delete text items.
    var textRetentionDays: Int

    /// 0 = never auto-delete image items.
    var imageRetentionDays: Int

    // MARK: - Keyboard shortcut

    /// e.g. `"v"` for Command+Shift+V.
    var shortcutKeyEquivalent: String

    /// Raw `NSEvent.ModifierFlags` value (default: cmd + shift = 1048840).
    var shortcutModifierFlagsRaw: Int

    /// macOS virtual key code (default: 9 = "V" key).
    var shortcutKeyCode: Int

    // MARK: - Behaviour

    /// Whether the app launches at login via `SMAppService`.
    var launchAtLogin: Bool

    /// Whether the popup window floats above other windows.
    var windowAlwaysOnTop: Bool

    /// Set to true after the first launch; used to show welcome cards exactly once.
    var hasLaunchedBefore: Bool

    // MARK: - Init

    init(
        id: String = "singleton",
        textRetentionDays: Int = 7,
        imageRetentionDays: Int = 14,
        shortcutKeyEquivalent: String = "v",
        shortcutModifierFlagsRaw: Int = 262_144, // control key (NSEvent.ModifierFlags.control)
        shortcutKeyCode: Int = 9,  // V key
        launchAtLogin: Bool = true,
        windowAlwaysOnTop: Bool = false,
        hasLaunchedBefore: Bool = false
    ) {
        self.id = id
        self.textRetentionDays = textRetentionDays
        self.imageRetentionDays = imageRetentionDays
        self.shortcutKeyEquivalent = shortcutKeyEquivalent
        self.shortcutModifierFlagsRaw = shortcutModifierFlagsRaw
        self.shortcutKeyCode = shortcutKeyCode
        self.launchAtLogin = launchAtLogin
        self.windowAlwaysOnTop = windowAlwaysOnTop
        self.hasLaunchedBefore = hasLaunchedBefore
    }
}
