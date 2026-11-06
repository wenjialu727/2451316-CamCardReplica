import XCTest
@testable import CardCore

final class CardRepositoryTests: XCTestCase {

    // MARK: - CRUD

    func testSaveThenFetchAllPreservesInsertionOrder() async throws {
        let repo = InMemoryCardRepository()
        let first = TestSupport.card(name: "甲")
        let second = TestSupport.card(name: "乙")
        try await repo.save(first)
        try await repo.save(second)
        let all = try await repo.fetchAll()
        XCTAssertEqual(all.map(\.id), [first.id, second.id])
    }

    func testFetchById() async throws {
        let card = TestSupport.card()
        let repo = InMemoryCardRepository(seed: [card])
        let found = try await repo.fetch(id: card.id)
        XCTAssertEqual(found, card)
        let missing = try await repo.fetch(id: UUID())
        XCTAssertNil(missing)
    }

    func testSaveReplacesExistingCardById() async throws {
        let card = TestSupport.card(name: "旧名字")
        let repo = InMemoryCardRepository(seed: [card])
        var updated = card
        updated.name = "新名字"
        try await repo.save(updated)
        let all = try await repo.fetchAll()
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all.first?.name, "新名字")
    }

    func testDeleteRemovesCard() async throws {
        let card = TestSupport.card()
        let repo = InMemoryCardRepository(seed: [card])
        try await repo.delete(id: card.id)
        let remaining = try await repo.fetchAll()
        XCTAssertTrue(remaining.isEmpty)
    }

    func testDeleteUnknownThrowsNotFound() async {
        let repo = InMemoryCardRepository()
        let missing = UUID()
        do {
            try await repo.delete(id: missing)
            XCTFail("Expected notFound error")
        } catch let error as CardRepositoryError {
            XCTAssertEqual(error, .notFound(missing))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    // MARK: - Search

    func testSearchByName() async throws {
        let repo = InMemoryCardRepository(seed: [
            TestSupport.card(name: "王建国", company: "华诚科技"),
            TestSupport.card(name: "李芳", company: "晨光信息"),
        ])
        let results = try await repo.search(query: "王建国")
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.name, "王建国")
    }

    func testSearchEmptyQueryReturnsAll() async throws {
        let repo = InMemoryCardRepository(seed: [TestSupport.card()])
        let all = try await repo.search(query: "  ")
        XCTAssertEqual(all.count, 1)
    }

    // MARK: - Tags

    func testCardsTaggedFilter() async throws {
        let repo = InMemoryCardRepository(seed: [
            TestSupport.card(name: "甲", tags: ["客户"]),
            TestSupport.card(name: "乙", tags: ["会议"]),
            TestSupport.card(name: "丙", tags: ["客户", "会议"]),
        ])
        let customers = try await repo.cards(taggedWith: "客户")
        XCTAssertEqual(customers.map(\.name), ["甲", "丙"])
        let meetings = try await repo.cards(taggedWith: "会议")
        XCTAssertEqual(meetings.map(\.name), ["乙", "丙"])
    }

    func testCardsTaggedIsCaseInsensitive() async throws {
        let repo = InMemoryCardRepository(seed: [TestSupport.card(tags: ["Customer"])])
        let customers = try await repo.cards(taggedWith: "customer")
        XCTAssertEqual(customers.count, 1)
    }

    func testCardsTaggedWithEmptyReturnsAll() async throws {
        let repo = InMemoryCardRepository(seed: [TestSupport.card()])
        let all = try await repo.cards(taggedWith: "  ")
        XCTAssertEqual(all.count, 1)
    }

    func testRemoveTagFromAllCards() async throws {
        let repo = InMemoryCardRepository(seed: [
            TestSupport.card(name: "甲", tags: ["客户"]),
            TestSupport.card(name: "丙", tags: ["客户", "会议"]),
        ])
        try await repo.removeTagFromAllCards("客户")
        let all = try await repo.fetchAll()
        XCTAssertTrue(all.allSatisfy { !$0.tags.contains("客户") })
        XCTAssertEqual(all.first { $0.name == "丙" }?.tags, ["会议"])
    }

    // MARK: - Concurrency

    func testConcurrentSavesAreSafe() async throws {
        let repo = InMemoryCardRepository()
        let count = 200
        await withTaskGroup(of: Void.self) { group in
            for index in 0..<count {
                group.addTask {
                    try? await repo.save(TestSupport.card(name: "名片\(index)"))
                }
            }
        }
        let all = try await repo.fetchAll()
        XCTAssertEqual(all.count, count)
    }
}
