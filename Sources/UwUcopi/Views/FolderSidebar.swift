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
                        folderButton(folder)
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
                    .foregroundStyle(selectedFolder == nil ? .pink : .secondary)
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

    // MARK: - Folder Button

    private func folderButton(_ folder: ClipFolder) -> some View {
        Button {
            selectedFolder = folder
        } label: {
            HStack(spacing: 6) {
                Image(systemName: selectedFolder?.id == folder.id ? "folder.fill" : "folder")
                    .font(.system(size: 12))
                    .foregroundStyle(selectedFolder?.id == folder.id ? .pink : .secondary)
                Text(folder.name)
                    .font(.system(size: 12))
                    .foregroundStyle(selectedFolder?.id == folder.id ? .primary : .secondary)
                    .lineLimit(1)
                Spacer()
                if folder.itemCount > 0 {
                    Text("\(folder.itemCount)")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary.opacity(0.6))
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
                .fill(selectedFolder?.id == folder.id ? Color.white.opacity(0.08) : .clear)
        )
        // Accept dragged cards
        .onDrop(of: [.text], isTargeted: nil) { providers in
            handleDrop(providers: providers, folder: folder)
            return true
        }
        .contextMenu {
            Button {
                folderToRename = folder
                renameText = folder.name
            } label: {
                Label("Rename", systemImage: "pencil")
            }
            Divider()
            Button(role: .destructive) {
                deleteFolder(folder)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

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
