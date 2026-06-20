import Foundation
import SwiftData

// MARK: - Auto-Delete Model Actor

@ModelActor
actor AutoDeleteActor {
    /// Delete items whose retention has expired.
    /// - Parameters:
    ///   - textRetentionDays: 0 = never delete text
    ///   - imageRetentionDays: 0 = never delete images
    ///   - now: reference date for expiry calculation
    /// - Returns: number of items removed
    func deleteExpired(
        textRetentionDays: Int,
        imageRetentionDays: Int,
        now: Date
    ) -> Int {
        let allItems = (try? modelContext.fetch(FetchDescriptor<ClipItem>())) ?? []
        let allFolders = (try? modelContext.fetch(FetchDescriptor<ClipFolder>())) ?? []

        // Build a set of exempt item IDs: pinned items + items inside any folder.
        var exemptIDs = Set<UUID>()
        for item in allItems where item.isPinned {
            exemptIDs.insert(item.id)
        }
        for folder in allFolders {
            for id in folder.itemOrder {
                exemptIDs.insert(id)
            }
        }

        var removed = 0

        for item in allItems {
            guard !exemptIDs.contains(item.id) else { continue }

            // Determine retention days based on content type.
            let retentionDays: Int
            switch item.contentType {
            case .text:
                guard textRetentionDays > 0 else { continue }
                retentionDays = textRetentionDays
            case .image:
                guard imageRetentionDays > 0 else { continue }
                retentionDays = imageRetentionDays
            }

            // The base date: either the unpin date (if it was exempt before),
            // or the last-copied date (most recent capture).
            let baseDate = item.unpinnedAt ?? item.lastCopiedAt

            let expiry = Calendar.current.date(
                byAdding: .day,
                value: retentionDays,
                to: baseDate
            ) ?? baseDate

            if now >= expiry {
                modelContext.delete(item)
                removed += 1
            }
        }

        if removed > 0 {
            try? modelContext.save()
        }

        return removed
    }
}

// MARK: - Auto-Delete Service

/// Periodically removes expired clipboard items according to retention settings.
/// Pinned items and items inside folders are always exempt.
/// Items that were unpinned / removed from their last folder start counting
/// from `unpinnedAt`; otherwise the countdown runs from `lastCopiedAt`.
final class AutoDeleteService: @unchecked Sendable {

    private var timer: DispatchSourceTimer?
    private let modelContainer: ModelContainer

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    // MARK: - Lifecycle

    func start() {
        guard timer == nil else { return }

        let queue = DispatchQueue(label: "com.uwucopi.autodelete", qos: .background)
        let source = DispatchSource.makeTimerSource(queue: queue)
        // Run every 30 minutes; first fire after 30 seconds to avoid blocking launch.
        source.schedule(
            deadline: .now() + 30,
            repeating: .seconds(1_800),
            leeway: .seconds(60)
        )
        source.setEventHandler { [weak self] in
            self?.performCleanup()
        }
        source.resume()
        timer = source

        // Also run immediately on start for a "launch cleanup".
        DispatchQueue.global(qos: .background).asyncAfter(deadline: .now() + 10) { [weak self] in
            self?.performCleanup()
        }

        #if DEBUG
        print("🧹 AutoDeleteService started (interval: 30 min)")
        #endif
    }

    func stop() {
        timer?.cancel()
        timer = nil
    }

    /// Force an immediate cleanup; useful after the user changes retention settings.
    func cleanupNow() {
        DispatchQueue.global(qos: .background).async { [weak self] in
            self?.performCleanup()
        }
    }

    // MARK: - Cleanup

    private func performCleanup() {
        Task { @MainActor in
            let ctx = modelContainer.mainContext
            let fetch = FetchDescriptor<AppSettings>(predicate: #Predicate { $0.id == "singleton" })
            guard let settings = try? ctx.fetch(fetch).first else { return }

            let textDays  = settings.textRetentionDays
            let imageDays = settings.imageRetentionDays
            let now = Date()

            let actor = AutoDeleteActor(modelContainer: modelContainer)
            let count = await actor.deleteExpired(
                textRetentionDays: textDays,
                imageRetentionDays: imageDays,
                now: now
            )
            #if DEBUG
            if count > 0 { print("🧹 Auto-deleted \(count) expired items") }
            #endif
        }
    }
}
