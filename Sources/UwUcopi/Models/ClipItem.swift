import Foundation
import SwiftData

@Model
final class ClipItem {

    // MARK: - Stored Properties

    @Attribute(.unique) var id: UUID

    /// Discriminator: `"text"` or `"image"`.
    var contentTypeRaw: String

    /// The copied text (nil for image items).
    var textContent: String?

    /// Raw image bytes stored externally to keep the SQLite row small.
    @Attribute(.externalStorage) var imageData: Data?

    /// When this content was first seen.
    var createdAt: Date

    /// Updated every time the same content is re-copied; used for timeline sorting.
    var lastCopiedAt: Date

    /// Whether the user has pinned this item.
    var isPinned: Bool

    /// Set to `Date()` when the item is unpinned or removed from its last folder.
    /// `nil` means the item is currently exempt from auto-deletion.
    var unpinnedAt: Date?

    /// SHA-256 digest of the content, used for fast deduplication lookups.
    var contentHash: String?

    // MARK: - Relationships

    /// Many-to-many: which folders contain this item.
    /// Inverse is declared on `ClipFolder.items`.
    @Relationship(deleteRule: .nullify)
    var folders: [ClipFolder] = []

    // MARK: - Computed

    var contentType: ContentType {
        get { ContentType(rawValue: contentTypeRaw) ?? .text }
        set { contentTypeRaw = newValue.rawValue }
    }

    /// An item is immune to auto-deletion while it is pinned or inside any folder.
    var isAutoDeleteExempt: Bool {
        isPinned || !folders.isEmpty
    }

    // MARK: - Init

    init(
        id: UUID = UUID(),
        contentType: ContentType,
        textContent: String? = nil,
        imageData: Data? = nil,
        contentHash: String? = nil,
        createdAt: Date = Date(),
        lastCopiedAt: Date = Date(),
        isPinned: Bool = false
    ) {
        self.id = id
        self.contentTypeRaw = contentType.rawValue
        self.textContent = textContent
        self.imageData = imageData
        self.contentHash = contentHash
        self.createdAt = createdAt
        self.lastCopiedAt = lastCopiedAt
        self.isPinned = isPinned
    }
}

// MARK: - ContentType

enum ContentType: String, Codable {
    case text
    case image
}
