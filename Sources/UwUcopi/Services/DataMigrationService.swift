import Foundation
import SwiftData

/// Creates the `ModelContainer` and inserts default settings on first launch.
enum DataMigrationService {

    /// The directory where the SQLite store lives.
    static var storeURL: URL {
        let appSupport = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first!

        let dir = appSupport.appendingPathComponent("UwUcopi")
        try? FileManager.default.createDirectory(
            at: dir,
            withIntermediateDirectories: true
        )
        return dir.appendingPathComponent("store.sqlite")
    }

    /// Builds and returns a `ModelContainer` registered with all three model types.
    @MainActor
    static func makeContainer() throws -> ModelContainer {
        let schema = Schema([ClipItem.self, ClipFolder.self, AppSettings.self])

        let config = ModelConfiguration(
            url: storeURL,
            allowsSave: true
        )

        let container = try ModelContainer(for: schema, configurations: [config])

        // Insert the singleton settings record if it doesn't exist yet.
        let ctx = container.mainContext
        let fetchDescriptor = FetchDescriptor<AppSettings>(
            predicate: #Predicate { $0.id == "singleton" }
        )
        if (try? ctx.fetch(fetchDescriptor).first) == nil {
            ctx.insert(AppSettings())
            try ctx.save()
        }

        return container
    }
}
