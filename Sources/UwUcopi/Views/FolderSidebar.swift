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

            // Draggable folder list
            List(selection: $selectedFolder) {
                // "All Clips" is not a real folder, so exclude from drag.
                allClipsRow
                    .tag(nil as ClipFolder?)
                    .listRowSeparator(.hidden)

                ForEach(folders) { folder in
                    folderRow(folder)
                        .tag(folder as ClipFolder?)
                        .listRowSeparator(.hidden)
                }
                .onMove(perform: moveFolders)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .environment(\.defaultMinListRowHeight, 0)
        }
        .frame(width: 146)
        // New folder alert
        .alert("New Folder", isPresented: $showNewFolderAlert) {
            TextField("Name", text: $newFolderName)
            Button("Create") { createFolder() }
            Button("Cancel", role: .cancel) {}
        }
        // Rename alert
        .alert("Rename", isPresented: .constant(folderToRename != nil)) {
            TextField("Name", text: $renameText)
            Button("Save") { commitRename() }
            Button("Cancel", role: .cancel) { folderToRename = nil }
        }
    }

    // MARK: - All Clips Row

    private var allClipsRow: some View {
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
        }
        .buttonStyle(.plain)
    }

    // MARK: - Folder Row

    private func folderRow(_ folder: ClipFolder) -> some View {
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
        .contentShape(Rectangle())  // whole row tappable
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

    private func moveFolders(from source: IndexSet, to destination: Int) {
        var ordered = folders
        ordered.move(fromOffsets: source, toOffset: destination)
        for (i, folder) in ordered.enumerated() {
            folder.sortOrder = i
        }
        try? modelContext.save()
    }
}
