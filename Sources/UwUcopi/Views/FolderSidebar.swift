import SwiftUI
import SwiftData

struct FolderSidebar: View {
    @Binding var selectedFolder: ClipFolder?

    @Query(sort: \ClipFolder.sortOrder)
    private var folders: [ClipFolder]

    @Environment(\.modelContext) private var modelContext

    @State private var showNewFolderAlert = false
    @State private var newFolderName = ""
    @State private var folderToRename: ClipFolder?
    @State private var renameText = ""
    @State private var draggedFolder: ClipFolder?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Folders")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    newFolderName = ""
                    showNewFolderAlert = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .medium))
                }
                .buttonStyle(.plain)
                .help("New Folder")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)

            Divider().opacity(0.3)

            // Folder list — explicit buttons for reliable tap handling
            ScrollView {
                LazyVStack(spacing: 1) {
                    // All Clips
                    allClipsButton

                    ForEach(folders) { folder in
                        FolderRowView(
                            folder: folder,
                            isSelected: selectedFolder?.id == folder.id,
                            onSelect: { selectedFolder = folder },
                            onDrop: { providers in
                                handleDrop(providers: providers, folder: folder)
                            },
                            onRename: {
                                folderToRename = folder
                                renameText = folder.name
                            },
                            onDelete: {
                                deleteFolder(folder)
                            }
                        )
                        .onDrag {
                            draggedFolder = folder
                            return NSItemProvider(object: folder.id.uuidString as NSString)
                        }
                        .onDrop(
                            of: [.text],
                            delegate: FolderDropDelegate(
                                folder: folder,
                                folders: folders,
                                draggedFolder: $draggedFolder,
                                onReorder: { source, dest in
                                    moveFolders(from: source, to: dest)
                                }
                            )
                        )
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
            }
        }
        .frame(width: 146)
        .alert("New Folder", isPresented: $showNewFolderAlert) {
            TextField("Name", text: $newFolderName)
            Button("Create") { createFolder() }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Rename", isPresented: .constant(folderToRename != nil)) {
            TextField("Name", text: $renameText)
            Button("Save") { commitRename() }
            Button("Cancel", role: .cancel) { folderToRename = nil }
        }
    }

    // MARK: - All Clips

    private var allClipsButton: some View {
        Button {
            selectedFolder = nil
        } label: {
            HStack(spacing: 6) {
                Image(systemName: selectedFolder == nil ? "tray.fill" : "tray")
                    .font(.system(size: 12))
                    .foregroundStyle(selectedFolder == nil ? Color(red: 1.0, green: 0.45, blue: 0.55) : .secondary)
                Text("All Clips")
                    .font(.system(size: 12))
                    .foregroundStyle(selectedFolder == nil ? .primary : .secondary)
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(selectedFolder == nil ? Color.white.opacity(0.08) : .clear)
        )
    }

    // MARK: - Folder Row (replaced by FolderRowView below)
    // (function removed — see FolderRowView struct at end of file)

    // MARK: - Actions

    private func createFolder() {
        guard !newFolderName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let folder = ClipFolder(
            name: newFolderName.trimmingCharacters(in: .whitespaces),
            sortOrder: folders.count
        )
        modelContext.insert(folder)
        try? modelContext.save()
    }

    private func deleteFolder(_ folder: ClipFolder) {
        if selectedFolder?.id == folder.id {
            selectedFolder = nil
        }
        modelContext.delete(folder)
        try? modelContext.save()
    }

    private func commitRename() {
        guard let folder = folderToRename, !renameText.isEmpty else {
            folderToRename = nil
            return
        }
        folder.name = renameText.trimmingCharacters(in: .whitespaces)
        folderToRename = nil
        try? modelContext.save()
    }

    private func handleDrop(providers: [NSItemProvider], folder: ClipFolder) {
        let folderID = folder.id
        for provider in providers {
            _ = provider.loadObject(ofClass: NSString.self) { uuidString, _ in
                guard let uuidString = uuidString as? String,
                      let itemUUID = UUID(uuidString: uuidString) else { return }
                Task { @MainActor in
                    let itemFetch = FetchDescriptor<ClipItem>(
                        predicate: #Predicate { $0.id == itemUUID }
                    )
                    let folderFetch = FetchDescriptor<ClipFolder>(
                        predicate: #Predicate { $0.id == folderID }
                    )
                    guard let item = try? modelContext.fetch(itemFetch).first,
                          let folder = try? modelContext.fetch(folderFetch).first else { return }
                    item.folders.append(folder)
                    folder.addItem(item)
                    item.unpinnedAt = nil
                    try? modelContext.save()
                }
            }
        }
    }

    private func moveFolders(from source: Int, to destination: Int) {
        var ordered = folders
        let moved = ordered.remove(at: source)
        let dest = min(destination, ordered.count)
        ordered.insert(moved, at: dest)
        for (i, folder) in ordered.enumerated() {
            folder.sortOrder = i
        }
        try? modelContext.save()
    }
}

// MARK: - Drop Delegate

private struct FolderDropDelegate: DropDelegate {
    let folder: ClipFolder
    let folders: [ClipFolder]
    @Binding var draggedFolder: ClipFolder?
    let onReorder: (Int, Int) -> Void

    func performDrop(info: DropInfo) -> Bool {
        draggedFolder = nil
        return true
    }

    func dropEntered(info: DropInfo) {
        guard let dragged = draggedFolder,
              let fromIdx = folders.firstIndex(where: { $0.id == dragged.id }),
              let toIdx = folders.firstIndex(where: { $0.id == folder.id }),
              fromIdx != toIdx else { return }
        onReorder(fromIdx, toIdx)
    }
}

// MARK: - Folder Row View

private struct FolderRowView: View {
    let folder: ClipFolder
    let isSelected: Bool
    let onSelect: () -> Void
    let onDrop: ([NSItemProvider]) -> Void
    let onRename: () -> Void
    let onDelete: () -> Void

    @State private var isDropTarget = false

    // Soft accent pink — matches the app's glass-tint aesthetic.
    private static let softPink = Color(red: 1.0, green: 0.45, blue: 0.55)
    private static let softPinkBorder = Color(red: 1.0, green: 0.45, blue: 0.55).opacity(0.4)

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 6) {
                Image(systemName: (isDropTarget || isSelected) ? "folder.fill" : "folder")
                    .font(.system(size: 12))
                    .foregroundStyle(isDropTarget ? Self.softPink : (isSelected ? Self.softPink : .secondary))
                Text(folder.name)
                    .font(.system(size: 12, weight: isDropTarget ? .semibold : .regular))
                    .foregroundStyle(isDropTarget ? Self.softPink : (isSelected ? .primary : .secondary))
                    .lineLimit(1)
                Spacer()
                if folder.itemCount > 0 {
                    Text("\(folder.itemCount)")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary.opacity(0.6))
                }
                if isDropTarget {
                    Image(systemName: "arrow.down.to.line")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Self.softPink)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.white.opacity(isDropTarget ? 0.18 : (isSelected ? 0.08 : 0)))
        )
        .overlay {
            if isDropTarget {
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Self.softPinkBorder, lineWidth: 1.5)
                    .allowsHitTesting(false)
            }
        }
        .scaleEffect(isDropTarget ? 1.03 : 1.0)
        .animation(.easeOut(duration: 0.15), value: isDropTarget)
        .onDrop(of: [.text], isTargeted: $isDropTarget) { providers in
            onDrop(providers)
            return true
        }
        .contextMenu {
            Button("Rename", action: onRename)
            Divider()
            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}
