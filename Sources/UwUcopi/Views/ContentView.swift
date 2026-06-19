import SwiftUI

struct ContentView: View {
    @State private var isWindowPinned = false
    @State private var searchQuery = ""

    var body: some View {
        VStack(spacing: 0) {
            topBar
            TimelineView(searchQuery: searchQuery)
        }
        .frame(minWidth: 300, minHeight: 300)
        .glassBackground(cornerRadius: 16)
        .padding(4)
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack(spacing: 8) {
            HeartIcon()
                .stroke(
                    Color(red: 1.0, green: 0.45, blue: 0.55).opacity(0.7),
                    lineWidth: 1.5
                )
                .frame(width: 14, height: 14)

            searchField

            Spacer()

            pinButton

            settingsButton
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    // MARK: - Search

    private var searchField: some View {
        HStack(spacing: 4) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            TextField("Search...", text: $searchQuery)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
            if !searchQuery.isEmpty {
                Button {
                    searchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(.ultraThinMaterial)
        )
    }

    // MARK: - Pin Button

    private var pinButton: some View {
        Button {
            isWindowPinned.toggle()
            if let window = NSApp.windows.first(where: { $0.identifier == .init("UwUcopiPopup") }) {
                window.level = isWindowPinned ? .floating : .normal
            }
        } label: {
            Image(systemName: isWindowPinned ? "pin.fill" : "pin")
                .font(.system(size: 13))
                .foregroundStyle(isWindowPinned ? Color(red: 1.0, green: 0.45, blue: 0.55) : .secondary)
                .frame(width: 24, height: 24)
        }
        .buttonStyle(.plain)
        .help(isWindowPinned ? "Unpin window" : "Pin window on top")
    }

    // MARK: - Settings Button

    private var settingsButton: some View {
        Button {
            // Phase 7
        } label: {
            Image(systemName: "gearshape")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .frame(width: 24, height: 24)
        }
        .buttonStyle(.plain)
        .help("Settings")
    }
}
