import SwiftUI
import SwiftData

struct FolderSidebar: View {
    @Binding var selectedFolder: ClipFolder?

    @Query(sort: \ClipFolder.createdAt)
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

            Divider()
                .opacity(0.3)

            // List
            ScrollView {
                LazyVStack(spacing: 2) {
                    // "All" option
                    FolderRow(
                        name: "All Clips",
                        count: 0,  // counts are in the timeline
                        isSelected: selectedFolder == nil
                    ) {
                        selectedFolder = nil
                    }
                    .opacity(0.7)

                    ForEach(folders) { folder in
                        FolderRow(
                            name: folder.name,
                            count: folder.itemCount,
                            isSelected: selectedFolder?.id == folder.id
                        ) {
                            selectedFolder = folder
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
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
            }
        }
        .frame(width: 140)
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

    private func createFolder() {
        guard !newFolderName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let folder = ClipFolder(name: newFolderName.trimmingCharacters(in: .whitespaces))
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
}

// MARK: - Folder Row

private struct FolderRow: View {
    let name: String
    let count: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: isSelected ? "folder.fill" : "folder")
                    .font(.system(size: 11))
                    .foregroundStyle(isSelected ? .pink : .secondary)
                Text(name)
                    .font(.system(size: 12))
                    .foregroundStyle(isSelected ? .primary : .secondary)
                    .lineLimit(1)
                Spacer()
                if count > 0 {
                    Text("\(count)")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary.opacity(0.6))
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isSelected ? Color.white.opacity(0.08) : .clear)
        )
    }
}
