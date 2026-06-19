import SwiftUI
import UniformTypeIdentifiers

/// Shows the contents of a selected folder.
struct FolderDetailView: View {
    let folder: ClipFolder?

    @Environment(\.modelContext) private var modelContext

    @State private var draggedItem: ClipItem?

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

                // Cards
                if folder.orderedItems.isEmpty {
                    Spacer()
                    Text("No items in this folder")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 5) {
                            ForEach(folder.orderedItems) { item in
                                ClipCard(item: item)
                                    .onDrag {
                                        draggedItem = item
                                        return NSItemProvider(object: item.id.uuidString as NSString)
                                    }
                                    .onDrop(
                                        of: [.text],
                                        delegate: ItemDropDelegate(
                                            item: item,
                                            items: folder.orderedItems,
                                            draggedItem: $draggedItem,
                                            onReorder: { source, dest in
                                                folder.moveItem(from: IndexSet(integer: source), to: dest)
                                                try? modelContext.save()
                                            }
                                        )
                                    )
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
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                    }
                }
            }
        }
    }
}

// MARK: - Drop Delegate

private struct ItemDropDelegate: DropDelegate {
    let item: ClipItem
    let items: [ClipItem]
    @Binding var draggedItem: ClipItem?
    let onReorder: (Int, Int) -> Void

    func performDrop(info: DropInfo) -> Bool {
        draggedItem = nil
        return true
    }

    func dropEntered(info: DropInfo) {
        guard let dragged = draggedItem,
              let fromIdx = items.firstIndex(where: { $0.id == dragged.id }),
              let toIdx = items.firstIndex(where: { $0.id == item.id }),
              fromIdx != toIdx else { return }
        onReorder(fromIdx, toIdx)
    }
}
