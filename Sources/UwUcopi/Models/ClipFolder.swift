import Foundation
import SwiftData

@Model
final class ClipFolder {

    @Attribute(.unique) var id: UUID

    /// User-visible folder name.
    var name: String

    var createdAt: Date

    /// Many-to-many relationship — items that belong to this folder.
    /// When the folder is deleted, items are kept (`.nullify`).
    @Relationship(deleteRule: .nullify, inverse: \ClipItem.folders)
    var items: [ClipItem] = []

    /// How many items are in this folder.
    var itemCount: Int { items.count }

    init(
        id: UUID = UUID(),
        name: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
    }
}
