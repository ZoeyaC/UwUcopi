import SwiftUI

/// Shows the contents of a selected folder, or the full timeline.
struct FolderDetailView: View {
    let folder: ClipFolder?

    @Environment(\.modelContext) private var modelContext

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

                // Draggable card list
                if folder.orderedItems.isEmpty {
                    Spacer()
                    Text("No items in this folder")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Spacer()
                } else {
                    List {
                        ForEach(folder.orderedItems, id: \.id) { item in
                            ClipCard(item: item)
                                .listRowSeparator(.hidden)
                                .contextMenu {
                                    Button {
                                        folder.removeItem(item)
                                        if item.folders.isEmpty {
                                            item.unpinnedAt = Date()
                                        }
                                        try? modelContext.save()
                                    } label: {
                                        Label("Remove from Folder", systemImage: "folder.badge.minus")
                                    }
                                }
                        }
                        .onMove { source, dest in
                            folder.moveItem(from: source, to: dest)
                            try? modelContext.save()
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .environment(\.defaultMinListRowHeight, 0)
                }
            }
        }
    }
}
