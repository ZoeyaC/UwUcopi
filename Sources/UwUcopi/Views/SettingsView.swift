import SwiftUI
import SwiftData
import ServiceManagement
import AppKit

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query(filter: #Predicate<AppSettings> { $0.id == "singleton" })
    private var settings: [AppSettings]

    @State private var isRecordingShortcut = false
    @State private var launchError: String?
    @State private var recordMonitor: Any?

    private var appSettings: AppSettings? { settings.first }

    var body: some View {
        if let s = appSettings {
            VStack(spacing: 0) {
                // Title bar
                HStack {
                    Text("Settings")
                        .font(.system(size: 14, weight: .semibold))
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

                Divider()

                ScrollView {
                    VStack(spacing: 16) {
                        retentionSection(s)
                        shortcutSection(s)
                        behaviourSection(s)
                        aboutSection
                    }
                    .padding(16)
                }
            }
            .frame(width: 320, height: 420)
            .glassBackground(cornerRadius: 14)
            .padding(3)
        }
    }

    // MARK: - Retention

    private func retentionSection(_ s: AppSettings) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("Retention", systemImage: "clock")

            VStack(spacing: 8) {
                retentionRow(label: "Text", value: Binding(
                    get: { s.textRetentionDays },
                    set: {
                        s.textRetentionDays = $0
                        try? modelContext.save()
                        NotificationCenter.default.post(name: .settingsDidChange, object: nil)
                    }
                ))
                Divider().opacity(0.3)
                retentionRow(label: "Images", value: Binding(
                    get: { s.imageRetentionDays },
                    set: {
                        s.imageRetentionDays = $0
                        try? modelContext.save()
                        NotificationCenter.default.post(name: .settingsDidChange, object: nil)
                    }
                ))
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 8).fill(.thinMaterial))

            HStack(spacing: 4) {
                Image(systemName: "info.circle")
                    .font(.system(size: 10))
                Text("0 = never auto-delete. Pinned & favorited items are exempt.")
            }
            .font(.system(size: 10))
            .foregroundStyle(.secondary)
        }
    }

    private func retentionRow(label: String, value: Binding<Int>) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 13))
            Spacer()
            Stepper("\(value.wrappedValue) days", value: value, in: 0...365)
                .font(.system(size: 12))
                .labelsHidden()
            Text("\(value.wrappedValue)")
                .font(.system(size: 13, weight: .medium))
                .frame(minWidth: 24, alignment: .trailing)
        }
    }

    // MARK: - Shortcut

    private func shortcutSection(_ s: AppSettings) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("Shortcut", systemImage: "command")

            HStack {
                Text(shortcutDisplayString(s))
                    .font(.system(size: 16, weight: .medium, design: .monospaced))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(.thinMaterial)
                    )

                Spacer()

                Button(isRecordingShortcut ? "Press keys…" : "Record") {
                    startRecording(s)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(isRecordingShortcut)
            }

            if isRecordingShortcut {
                Text("Press your desired key combination now…")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            Text("Works from any app — no extra permissions needed.")
                .font(.system(size: 10))
                .foregroundStyle(.secondary.opacity(0.7))
        }
    }

    private func startRecording(_ s: AppSettings) {
        isRecordingShortcut = true
        // Use local monitor — works without Accessibility permission
        // as long as UwUcopi is the active app (which it is when settings is open).
        recordMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard let key = event.charactersIgnoringModifiers, !key.isEmpty else { return event }
            let mods = event.modifierFlags.intersection([.command, .shift, .option, .control, .function])
            // Ignore standalone modifiers (Shift, Cmd, etc. — but allow fn/globe alone).
            guard !mods.isEmpty || key.rangeOfCharacter(from: .letters) != nil || key.rangeOfCharacter(from: .decimalDigits) != nil else { return event }
            s.shortcutKeyEquivalent = key
            s.shortcutModifierFlagsRaw = Int(mods.rawValue)
            s.shortcutKeyCode = Int(event.keyCode)
            try? modelContext.save()
            NotificationCenter.default.post(name: .shortcutDidChange, object: nil)
            stopRecording()
            return event
        }
        // Timeout after 15 seconds.
        let captured = recordMonitor
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) {
            if let m = captured { NSEvent.removeMonitor(m) }
            if isRecordingShortcut { isRecordingShortcut = false }
        }
    }

    private func stopRecording() {
        if let m = recordMonitor { NSEvent.removeMonitor(m) }
        recordMonitor = nil
        isRecordingShortcut = false
    }

    private func shortcutDisplayString(_ s: AppSettings) -> String {
        let flags = NSEvent.ModifierFlags(rawValue: UInt(s.shortcutModifierFlagsRaw))
        var parts: [String] = []
        if flags.contains(.function) { parts.append("🌐") }
        if flags.contains(.command)  { parts.append("⌘") }
        if flags.contains(.shift)    { parts.append("⇧") }
        if flags.contains(.option)   { parts.append("⌥") }
        if flags.contains(.control)  { parts.append("⌃") }
        parts.append(s.shortcutKeyEquivalent.uppercased())
        return parts.joined()
    }

    // MARK: - Behaviour

    private func behaviourSection(_ s: AppSettings) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("Behaviour", systemImage: "switch.2")

            VStack(spacing: 8) {
                ToggleRow(
                    label: "Launch at login",
                    isOn: Binding(
                        get: { s.launchAtLogin },
                        set: { newValue in
                            s.launchAtLogin = newValue
                            setLoginItem(enabled: newValue)
                            try? modelContext.save()
                        }
                    )
                )
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 8).fill(.thinMaterial))

            if let error = launchError {
                Text(error)
                    .font(.system(size: 10))
                    .foregroundStyle(.red)
            }
        }
    }

    private func setLoginItem(enabled: Bool) {
        do {
            let service = SMAppService.loginItem(identifier: "com.uwucopi.launcher")
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            launchError = error.localizedDescription
        }
    }

    // MARK: - About

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("About", systemImage: "heart")

            HStack {
                HeartIcon()
                    .stroke(Color(red: 1.0, green: 0.45, blue: 0.55), lineWidth: 1.5)
                    .frame(width: 32, height: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text("UwUcopi")
                        .font(.system(size: 13, weight: .semibold))
                    Text("Version 0.1.0")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 8).fill(.thinMaterial))
        }
    }

    // MARK: - Helpers

    private func sectionHeader(_ title: String, systemImage: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Toggle Row

private struct ToggleRow: View {
    let label: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            Text(label)
                .font(.system(size: 13))
        }
        .toggleStyle(.switch)
    }
}
