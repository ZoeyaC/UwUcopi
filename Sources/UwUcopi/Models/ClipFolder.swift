import Foundation
import SwiftData

@Model
final class ClipFolder {

    @Attribute(.unique) var id: UUID

    /// User-visible folder name.
    var name: String

    var createdAt: Date

    /// Position in the sidebar list (lower = first).
    var sortOrder: Int

    /// Ordered list of item UUIDs — defines the display order inside this folder.
    /// Kept in sync with the `items` relationship.
    var itemOrder: [UUID] = []

    /// Many-to-many relationship — items that belong to this folder.
    /// When the folder is deleted, items are kept (`.nullify`).
    @Relationship(deleteRule: .nullify, inverse: \ClipItem.folders)
    var items: [ClipItem] = []

    /// How many items are in this folder.
    var itemCount: Int { items.count }

    init(
        id: UUID = UUID(),
        name: String,
        createdAt: Date = Date(),
        sortOrder: Int = 0
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.sortOrder = sortOrder
    }

    /// Items sorted by `itemOrder`, falling back to `lastCopiedAt` descending.
    var orderedItems: [ClipItem] {
        var lookup: [UUID: ClipItem] = [:]
        for item in items { lookup[item.id] = item }
        var result: [ClipItem] = []
        for uuid in itemOrder {
            if let item = lookup[uuid] {
                result.append(item)
                lookup.removeValue(forKey: uuid)
            }
        }
        // Append any items not in itemOrder (e.g. added programmatically).
        let remaining = lookup.values.sorted { $0.lastCopiedAt > $1.lastCopiedAt }
        result.append(contentsOf: remaining)
        return result
    }

    /// Add an item and track its position.
    func addItem(_ item: ClipItem) {
        if !items.contains(where: { $0.id == item.id }) {
            items.append(item)
        }
        if !itemOrder.contains(item.id) {
            itemOrder.insert(item.id, at: 0)  // newest first
        }
    }

    /// Remove an item from both the relationship and the ordering.
    func removeItem(_ item: ClipItem) {
        items.removeAll { $0.id == item.id }
        itemOrder.removeAll { $0 == item.id }
    }

    /// Move an item within the order.
    func moveItem(from source: IndexSet, to destination: Int) {
        itemOrder.move(fromOffsets: source, toOffset: destination)
    }
}
