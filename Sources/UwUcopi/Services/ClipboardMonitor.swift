import AppKit
import CryptoKit
import Foundation
import SwiftData

// MARK: - Model Actor (background writes)

@ModelActor
actor ClipStoreActor {
    /// Insert a new item or bump `lastCopiedAt` on a duplicate.
    func insertOrUpdate(
        contentType: ContentType,
        text: String? = nil,
        imageData: Data? = nil,
        contentHash: String,
        at date: Date
    ) {
        let fetchDescriptor = FetchDescriptor<ClipItem>(
            predicate: #Predicate {
                $0.contentHash == contentHash
            }
        )
        if let existing = try? modelContext.fetch(fetchDescriptor).first {
            existing.lastCopiedAt = date
        } else {
            let item = ClipItem(
                contentType: contentType,
                textContent: text,
                imageData: imageData,
                createdAt: date,
                lastCopiedAt: date
            )
            item.contentHash = contentHash
            modelContext.insert(item)
        }
        try? modelContext.save()
    }
}

// MARK: - Clipboard Monitor

final class ClipboardMonitor: @unchecked Sendable {

    private var timer: DispatchSourceTimer?
    private var lastChangeCount: Int
    private let modelContainer: ModelContainer

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        self.lastChangeCount = NSPasteboard.general.changeCount
    }

    // MARK: - Lifecycle

    func start() {
        guard timer == nil else { return }

        let queue = DispatchQueue(
            label: "com.uwucopi.clipboard-monitor",
            qos: .utility
        )
        let source = DispatchSource.makeTimerSource(queue: queue)
        source.schedule(
            deadline: .now(),
            repeating: .milliseconds(500),
            leeway: .milliseconds(50)
        )
        source.setEventHandler { [weak self] in
            self?.tick()
        }
        source.resume()
        timer = source

        #if DEBUG
        print("🎧 Clipboard monitor started (0.5 s interval)")
        #endif
    }

    func stop() {
        timer?.cancel()
        timer = nil
    }

    // MARK: - Tick

    private func tick() {
        let currentCount = DispatchQueue.main.sync {
            NSPasteboard.general.changeCount
        }
        guard currentCount != lastChangeCount else { return }
        lastChangeCount = currentCount

        // NSPasteboard must be read on the main thread.
        DispatchQueue.main.async { [weak self] in
            self?.capture()
        }
    }

    // MARK: - Capture (runs on main thread)

    private func capture() {
        let pb = NSPasteboard.general
        let types = pb.types ?? []
        let now = Date()

        if types.contains(.string),
           let text = pb.string(forType: .string),
           !text.isEmpty {
            let hash = text.data(using: .utf8).map { SHA256.hash(data: $0).hex } ?? ""
            Task { [weak self] in
                await self?.storeText(text, hash: hash, at: now)
            }
            return
        }

        if types.contains(.png) || types.contains(.tiff) {
            let imageType: NSPasteboard.PasteboardType =
                types.contains(.png) ? .png : .tiff
            if let data = pb.data(forType: imageType), !data.isEmpty {
                let hash = SHA256.hash(data: data).hex
                Task { [weak self] in
                    await self?.storeImage(data, hash: hash, at: now)
                }
            }
        }
    }

    // MARK: - Store (on ClipStoreActor)

    private func storeText(_ text: String, hash: String, at date: Date) async {
        let actor = ClipStoreActor(modelContainer: modelContainer)
        await actor.insertOrUpdate(
            contentType: .text,
            text: text,
            contentHash: hash,
            at: date
        )
    }

    private func storeImage(_ data: Data, hash: String, at date: Date) async {
        let actor = ClipStoreActor(modelContainer: modelContainer)
        await actor.insertOrUpdate(
            contentType: .image,
            imageData: data,
            contentHash: hash,
            at: date
        )
    }
}

// MARK: - SHA256 Hex Helper

private extension SHA256.Digest {
    var hex: String {
        compactMap { String(format: "%02x", $0) }.joined()
    }
}
