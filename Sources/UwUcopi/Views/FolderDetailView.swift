import SwiftUI

/// Shows the contents of a selected folder, or the full timeline.
struct FolderDetailView: View {
    let folder: ClipFolder?

    var body: some View {
        if let folder {
            VStack(spacing: 0) {
                // Breadcrumb
                HStack {
                    Text(folder.name)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.primary)
                    Text("· \(folder.itemCount) items")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)

                Divider().opacity(0.3)

                // Folder items
                ScrollView {
                    LazyVStack(spacing: 5) {
                        ForEach(folder.items.sorted(by: { $0.lastCopiedAt > $1.lastCopiedAt })) { item in
                            ClipCard(item: item)
                                .contextMenu {
                                    Button {
                                        removeFromFolder(item)
                                    } label: {
                                        Label("Remove from Folder", systemImage: "folder.badge.minus")
                                    }
                                }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                }
            }
        }
    }

    @Environment(\.modelContext) private var modelContext

    private func removeFromFolder(_ item: ClipItem) {
        if let idx = item.folders.firstIndex(where: { $0.id == folder?.id }) {
            item.folders.remove(at: idx)
            if item.folders.isEmpty {
                item.unpinnedAt = Date()
            }
            try? modelContext.save()
        }
    }
}
