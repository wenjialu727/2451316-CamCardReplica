import Foundation

/// File-backed `CardRepository` (Feature 9, T18). Persists `[BusinessCard]`
/// as Codable JSON with atomic writes, and optionally owns the card-image
/// lifecycle through a `CardImageStore`.
public actor JSONCardRepository: CardRepository {
    private var storage: [UUID: BusinessCard]
    private var insertionOrder: [UUID]
    private let fileURL: URL
    private let imageStore: CardImageStore?

    public init(fileURL: URL, imageStore: CardImageStore? = nil) {
        self.fileURL = fileURL
        self.imageStore = imageStore
        try? FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let snapshot = Self.loadSnapshot(from: fileURL)
        self.storage = snapshot.storage
        self.insertionOrder = snapshot.order
    }

    public func fetchAll() async throws -> [BusinessCard] {
        insertionOrder.compactMap { storage[$0] }
    }

    public func fetch(id: UUID) async throws -> BusinessCard? {
        storage[id]
    }

    /// Transactional save: memory is committed only after the JSON write
    /// succeeds, so a failed write can never leave the session showing a card
    /// that disappears on relaunch. Errors propagate unchanged.
    public func save(_ card: BusinessCard) async throws {
        var candidateStorage = storage
        var candidateOrder = insertionOrder
        if candidateStorage[card.id] == nil {
            candidateOrder.append(card.id)
        }
        candidateStorage[card.id] = card
        try persist(storage: candidateStorage, insertionOrder: candidateOrder)
        storage = candidateStorage
        insertionOrder = candidateOrder
    }

    public func delete(id: UUID) async throws {
        guard let removed = storage[id] else {
            throw CardRepositoryError.notFound(id)
        }
        var candidateStorage = storage
        candidateStorage.removeValue(forKey: id)
        let candidateOrder = insertionOrder.filter { $0 != id }
        try persist(storage: candidateStorage, insertionOrder: candidateOrder)
        storage = candidateStorage
        insertionOrder = candidateOrder
        if let imageStore {
            if let name = removed.originalImageFileName {
                try? imageStore.delete(name: name)
            }
            if let name = removed.processedImageFileName {
                try? imageStore.delete(name: name)
            }
        }
    }

    public func search(query: String) async throws -> [BusinessCard] {
        try await fetchAll().filter { CardSearch.matches($0, query: query) }
    }

    public func cards(taggedWith tag: String) async throws -> [BusinessCard] {
        let normalized = tag.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalized.isEmpty else { return try await fetchAll() }
        return try await fetchAll().filter { card in
            card.tags.contains { $0.lowercased() == normalized }
        }
    }

    public func removeTagFromAllCards(_ tag: String) async throws {
        let normalized = tag.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalized.isEmpty else { return }
        var candidateStorage = storage
        for (id, var card) in candidateStorage {
            card.tags = Set(card.tags.filter { $0.lowercased() != normalized })
            candidateStorage[id] = card
        }
        try persist(storage: candidateStorage, insertionOrder: insertionOrder)
        storage = candidateStorage
    }

    /// Pure, non-isolated snapshot loader: reads the store file and returns the
    /// decoded cards plus their insertion order. Never touches `self`, so it can
    /// be called from the (non-isolated) initializer of the actor.
    private static func loadSnapshot(
        from url: URL
    ) -> (storage: [UUID: BusinessCard], order: [UUID]) {
        var storage: [UUID: BusinessCard] = [:]
        var order: [UUID] = []
        guard let data = try? Data(contentsOf: url) else { return (storage, order) }
        do {
            let cards = try JSONDecoder().decode([BusinessCard].self, from: data)
            for card in cards {
                storage[card.id] = card
                order.append(card.id)
            }
        } catch {
            // Corrupt store: back the damaged file aside and fall back to an
            // empty store so the app can still launch and save new cards.
            let backupURL = url.appendingPathExtension("corrupted")
            try? FileManager.default.moveItem(at: url, to: backupURL)
        }
        return (storage, order)
    }

    private func persist(storage: [UUID: BusinessCard], insertionOrder: [UUID]) throws {
        let cards = insertionOrder.compactMap { storage[$0] }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(cards)
        try data.write(to: fileURL, options: .atomic)
    }
}
