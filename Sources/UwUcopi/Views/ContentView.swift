import SwiftUI
import SwiftData

struct ContentView: View {
    @State private var searchQuery = ""
    @State private var showSidebar = false
    @State private var selectedFolder: ClipFolder?
    @State private var showSettings = false
    @State private var sidebarWidth: CGFloat = 146

    @Environment(\.modelContext) private var modelContext
    @Environment(UndoStore.self) private var undoStore

    @Query(sort: \ClipFolder.createdAt)
    private var folders: [ClipFolder]

    @Query(filter: #Predicate<AppSettings> { $0.id == "singleton" })
    private var appSettings: [AppSettings]

    private var settings: AppSettings? { appSettings.first }

    private var isWindowPinned: Bool {
        settings?.windowAlwaysOnTop ?? false
    }

    var body: some View {
        HStack(spacing: 0) {
            // Sidebar
            if showSidebar {
                FolderSidebar(selectedFolder: $selectedFolder)
                    .frame(width: sidebarWidth)
                resizeHandle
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
            .onTapGesture {
                // Tap on empty space in main content → dismiss sidebar.
                if showSidebar {
                    withAnimation(.easeOut(duration: 0.15)) {
                        showSidebar = false
                    }
                }
            }
        }
        .frame(minWidth: 300, minHeight: 300)
        .glassBackground()
        .touchRipple()
        .simultaneousGesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                .onEnded { value in
                    NotificationCenter.default.post(
                        name: .liquidGlassRipple,
                        object: value.location
                    )
                }
        )
        .padding(5)
        .background(ScrollerPatcher())
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .onReceive(NotificationCenter.default.publisher(for: .undoLastAction)) { _ in
            performUndo()
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack(spacing: 8) {
            // Sidebar toggle — always-pink heart, left half filled when open
            Button {
                withAnimation(.easeOut(duration: 0.15)) {
                    showSidebar.toggle()
                }
            } label: {
                let pink = Color(red: 1.0, green: 0.45, blue: 0.55)
                ZStack {
                    if showSidebar {
                        // Left half filled
                        HeartIcon()
                            .fill(pink)
                            .frame(width: 15, height: 15)
                            .mask(alignment: .leading) {
                                Rectangle().frame(width: 7.5)
                            }
                    }
                    // Full outline
                    HeartIcon()
                        .stroke(pink, lineWidth: 1.5)
                        .frame(width: 15, height: 15)
                }
                .frame(width: 15, height: 15)
                .padding(8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(showSidebar ? "Hide folders" : "Show folders")

            searchField

            Spacer()

            pinButton

            settingsButton
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 2)
    }

    // MARK: - Resize Handle

    private var resizeHandle: some View {
        Rectangle()
            .fill(Color.white.opacity(0.01))  // nearly invisible
            .frame(width: 4)
            .contentShape(Rectangle())
            .onHover { inside in
                if inside {
                    NSCursor.resizeLeftRight.push()
                } else {
                    NSCursor.pop()
                }
            }
            .gesture(
                DragGesture()
                    .onChanged { value in
                        let newWidth = sidebarWidth + value.translation.width
                        sidebarWidth = min(max(newWidth, 100), 260)
                    }
                    .onEnded { _ in
                        // snap to reasonable range, persist if desired
                    }
            )
            .overlay(alignment: .center) {
                Rectangle()
                    .fill(Color.white.opacity(0.12))
                    .frame(width: 1)
            }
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
            RoundedRectangle(cornerRadius: 10)
                .fill(.thinMaterial)
        )
    }

    // MARK: - Pin Button

    private var pinButton: some View {
        Button {
            guard let s = settings else { return }
            s.windowAlwaysOnTop.toggle()
            try? modelContext.save()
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

    // MARK: - Undo

    private func performUndo() {
        guard let action = undoStore.lastAction else { return }
        undoStore.clear()

        switch action {
        case .delete(let data):
            undoDelete(data)
        case .pin(let itemID):
            undoPin(itemID)
        case .folder(let itemID, let folderID, let wasAdd):
            undoFolder(itemID: itemID, folderID: folderID, wasAdd: wasAdd)
        }
    }

    private func undoDelete(_ data: DeletedItemData) {
        let item = ClipItem(
            id: data.id,
            contentType: ContentType(rawValue: data.contentTypeRaw) ?? .text,
            textContent: data.textContent,
            imageData: data.imageData,
            contentHash: data.contentHash,
            createdAt: data.createdAt,
            lastCopiedAt: data.lastCopiedAt
        )
        item.isPinned = data.isPinned
        item.unpinnedAt = data.unpinnedAt
        modelContext.insert(item)
        // Re-link folders
        if !data.folderIDs.isEmpty {
            let allFolders = (try? modelContext.fetch(FetchDescriptor<ClipFolder>())) ?? []
            for folder in allFolders where data.folderIDs.contains(folder.id) {
                item.folders.append(folder)
                folder.addItem(item)
            }
        }
        try? modelContext.save()
    }

    private func undoPin(_ itemID: UUID) {
        let fetch = FetchDescriptor<ClipItem>(predicate: #Predicate { $0.id == itemID })
        guard let item = try? modelContext.fetch(fetch).first else { return }
        item.isPinned.toggle()
        item.unpinnedAt = item.isPinned ? nil : Date()
        try? modelContext.save()
    }

    private func undoFolder(itemID: UUID, folderID: UUID, wasAdd: Bool) {
        let itemFetch = FetchDescriptor<ClipItem>(predicate: #Predicate { $0.id == itemID })
        let folderFetch = FetchDescriptor<ClipFolder>(predicate: #Predicate { $0.id == folderID })
        guard let item = try? modelContext.fetch(itemFetch).first,
              let folder = try? modelContext.fetch(folderFetch).first else { return }

        if wasAdd {
            // Undo an add → remove from folder
            if let idx = item.folders.firstIndex(where: { $0.id == folderID }) {
                item.folders.remove(at: idx)
            }
            folder.removeItem(item)
            if item.folders.isEmpty {
                item.unpinnedAt = Date()
            }
        } else {
            // Undo a remove → add back to folder
            item.folders.append(folder)
            folder.addItem(item)
            item.unpinnedAt = nil
        }
        try? modelContext.save()
    }
}
