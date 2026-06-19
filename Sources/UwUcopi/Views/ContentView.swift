import SwiftUI
import SwiftData

struct ContentView: View {
    @State private var isWindowPinned = false
    @State private var searchQuery = ""
    @State private var showSidebar = false
    @State private var selectedFolder: ClipFolder?
    @State private var showSettings = false

    @Query(sort: \ClipFolder.createdAt)
    private var folders: [ClipFolder]

    var body: some View {
        HStack(spacing: 0) {
            // Sidebar
            if showSidebar {
                FolderSidebar(selectedFolder: $selectedFolder)
                Divider()
                    .opacity(0.3)
            }

            // Main content
            VStack(spacing: 0) {
                topBar

                if let folder = selectedFolder {
                    FolderDetailView(folder: folder)
                } else {
                    TimelineView(searchQuery: searchQuery)
                }
            }
        }
        .frame(minWidth: 280, minHeight: 260)
        .glassBackground(cornerRadius: 14)
        .padding(3)
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack(spacing: 8) {
            // Sidebar toggle
            Button {
                withAnimation(.easeOut(duration: 0.15)) {
                    showSidebar.toggle()
                }
            } label: {
                Image(systemName: showSidebar ? "sidebar.left" : "sidebar.left")
                    .font(.system(size: 13))
                    .foregroundStyle(showSidebar ? Color(red: 1.0, green: 0.45, blue: 0.55) : .secondary)
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)
            .help(showSidebar ? "Hide folders" : "Show folders")

            searchField

            Spacer()

            pinButton

            settingsButton
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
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
                .fill(.thinMaterial)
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
            showSettings = true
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
