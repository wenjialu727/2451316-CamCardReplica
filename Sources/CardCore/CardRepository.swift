import Foundation

/// Data-access contract for business cards. Deterministic operations only;
/// the UI layer never touches storage details. The W5 persistence
/// implementation (T18) conforms to this same protocol.
public protocol CardRepository: Sendable {
    func fetchAll() async throws -> [BusinessCard]
    func fetch(id: UUID) async throws -> BusinessCard?
    func save(_ card: BusinessCard) async throws
    func delete(id: UUID) async throws
    func search(query: String) async throws -> [BusinessCard]
    func cards(taggedWith tag: String) async throws -> [BusinessCard]
    func removeTagFromAllCards(_ tag: String) async throws
}

public enum CardRepositoryError: Error, Equatable, Sendable {
    case notFound(UUID)
}

/// Thread-safe in-memory repository (actor). Insertion order is preserved so
/// list rendering is deterministic. Persistence lands in W5 behind the same
/// protocol without touching the view models.
public actor InMemoryCardRepository: CardRepository {
    private var storage: [UUID: BusinessCard] = [:]
    private var insertionOrder: [UUID] = []

    public init(seed: [BusinessCard] = []) {
        for card in seed {
            storage[card.id] = card
            insertionOrder.append(card.id)
        }
    }

    public func fetchAll() async throws -> [BusinessCard] {
        insertionOrder.compactMap { storage[$0] }
    }

    public func fetch(id: UUID) async throws -> BusinessCard? {
        storage[id]
    }

    /// Inserts a new card or replaces an existing one by id.
    public func save(_ card: BusinessCard) async throws {
        if storage[card.id] == nil {
            insertionOrder.append(card.id)
        }
        storage[card.id] = card
    }

    public func delete(id: UUID) async throws {
        guard storage.removeValue(forKey: id) != nil else {
            throw CardRepositoryError.notFound(id)
        }
        insertionOrder.removeAll { $0 == id }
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
    }
}
