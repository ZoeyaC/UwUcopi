import Foundation
import SwiftData

/// Stores a single reversible user action so it can be undone with Ctrl+Z.
enum UndoAction {
    /// Undo a card deletion. Stores all the data needed to re-create the item.
    case delete(itemData: DeletedItemData)
    /// Undo a pin toggle. Stores the item UUID so we can flip it back.
    case pin(itemID: UUID)
    /// Undo a folder add/remove. Stores item UUID + folder UUID + whether it was an add.
    case folder(itemID: UUID, folderID: UUID, wasAdd: Bool)
}

/// Snapshot of a ClipItem's data so we can re-insert it on undo-delete.
struct DeletedItemData {
    let id: UUID
    let contentTypeRaw: String
    let textContent: String?
    let imageData: Data?
    let contentHash: String?
    let createdAt: Date
    let lastCopiedAt: Date
    let isPinned: Bool
    let unpinnedAt: Date?
    let folderIDs: [UUID]
}

/// Manages a single-entry undo stack. Only the most recent action is stored.
/// Calling undo() pops the stack.
@MainActor
@Observable
final class UndoStore {
    private(set) var lastAction: UndoAction?
    var canUndo: Bool { lastAction != nil }

    /// Push an action onto the stack (replaces any previous one).
    func push(_ action: UndoAction) {
        lastAction = action
    }

    /// Clear the stack without executing.
    func clear() {
        lastAction = nil
    }
}
