import Combine
import Foundation

/// Owns the card holder home state: list, empty state, search and mutations.
/// @MainActor + ObservableObject per the course MVVM material; the repository
/// stays behind a protocol so tests use an in-memory double.
@MainActor
public final class CardHolderViewModel: ObservableObject {
    @Published public private(set) var cards: [BusinessCard] = []
    @Published public private(set) var isLoading = false
    @Published public private(set) var errorMessage: String?
    @Published public var searchText = ""

    private let repository: any CardRepository

    public init(repository: any CardRepository) {
        self.repository = repository
    }

    /// True when the holder has no cards at all (T01 empty state).
    public var isEmpty: Bool {
        cards.isEmpty
    }

    /// Deterministic filtered view driven by searchText (T15).
    public var filteredCards: [BusinessCard] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return cards }
        return cards.filter { CardSearch.matches($0, query: query) }
    }

    public func loadCards() async {
        isLoading = true
        defer { isLoading = false }
        do {
            cards = try await repository.fetchAll()
            errorMessage = nil
        } catch {
            errorMessage = "加载名片失败：\(error.localizedDescription)"
        }
    }

    /// T12: a saved card must appear in the holder immediately.
    public func addCard(_ card: BusinessCard) async {
        do {
            try await repository.save(card)
            try await refresh()
            errorMessage = nil
        } catch {
            errorMessage = "保存名片失败：\(error.localizedDescription)"
        }
    }

    /// T17: a deleted card must disappear from the holder immediately.
    public func deleteCard(id: UUID) async {
        do {
            try await repository.delete(id: id)
            try await refresh()
            errorMessage = nil
        } catch {
            errorMessage = "删除名片失败：\(error.localizedDescription)"
        }
    }

    private func refresh() async throws {
        cards = try await repository.fetchAll()
    }
}
