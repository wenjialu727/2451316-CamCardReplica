import Foundation

/// File-backed `CardRepository` (Feature 9, T18). Persists `[BusinessCard]`
/// as Codable JSON with atomic writes, and optionally owns the card-image
/// lifecycle through a `CardImageStore`.
public actor JSONFileCardRepository: CardRepository {
    private var storage: [UUID: BusinessCard] = [:]
    private var insertionOrder: [UUID] = []
    private let fileURL: URL
    private let imageStore: CardImageStore?

    public init(fileURL: URL, imageStore: CardImageStore? = nil) {
        self.fileURL = fileURL
        self.imageStore = imageStore
        try? FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        if let data = try? Data(contentsOf: fileURL),
           let cards = try? JSONDecoder().decode([BusinessCard].self, from: data) {
            for card in cards {
                storage[card.id] = card
                insertionOrder.append(card.id)
            }
        }
    }

    public func fetchAll() async throws -> [BusinessCard] {
        insertionOrder.compactMap { storage[$0] }
    }

    public func fetch(id: UUID) async throws -> BusinessCard? {
        storage[id]
    }

    public func save(_ card: BusinessCard) async throws {
        if storage[card.id] == nil {
            insertionOrder.append(card.id)
        }
        storage[card.id] = card
        try persist()
    }

    public func delete(id: UUID) async throws {
        guard let removed = storage.removeValue(forKey: id) else {
            throw CardRepositoryError.notFound(id)
        }
        insertionOrder.removeAll { $0 == id }
        if let imageStore {
            if let name = removed.originalImageFileName {
                try? imageStore.delete(name: name)
            }
            if let name = removed.processedImageFileName {
                try? imageStore.delete(name: name)
            }
        }
        try persist()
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
        for (id, var card) in storage {
            card.tags = Set(card.tags.filter { $0.lowercased() != normalized })
            storage[id] = card
        }
        try persist()
    }

    private func persist() throws {
        let cards = insertionOrder.compactMap { storage[$0] }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(cards)
        try data.write(to: fileURL, options: .atomic)
    }
}
