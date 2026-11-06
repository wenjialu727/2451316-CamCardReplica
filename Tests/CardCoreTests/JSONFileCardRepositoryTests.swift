import Foundation
import XCTest
@testable import CardCore

final class JSONFileCardRepositoryTests: XCTestCase {

    private func tempFileURL() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("JSONFileCardRepositoryTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("cards.json")
    }

    func testSaveThenReloadPreservesCardsAndOrder() async throws {
        let url = try tempFileURL()
        let first = TestSupport.card(name: "甲")
        let second = TestSupport.card(name: "乙")

        do {
            let repo = JSONFileCardRepository(fileURL: url)
            try await repo.save(first)
            try await repo.save(second)
        }

        let reloaded = JSONFileCardRepository(fileURL: url)
        let all = try await reloaded.fetchAll()
        XCTAssertEqual(all.map(\.name), ["甲", "乙"])
        XCTAssertEqual(all.map(\.id), [first.id, second.id])
    }

    func testSaveReplacesExistingCardById() async throws {
        let url = try tempFileURL()
        let card = TestSupport.card(name: "旧名字")
        let repo = JSONFileCardRepository(fileURL: url)
        try await repo.save(card)

        var updated = card
        updated.name = "新名字"
        try await repo.save(updated)

        let reloaded = JSONFileCardRepository(fileURL: url)
        let all = try await reloaded.fetchAll()
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all.first?.name, "新名字")
    }

    func testDeleteRemovesCard() async throws {
        let url = try tempFileURL()
        let card = TestSupport.card()
        let repo = JSONFileCardRepository(fileURL: url)
        try await repo.save(card)
        try await repo.delete(id: card.id)

        let remaining = try await repo.fetchAll()
        XCTAssertTrue(remaining.isEmpty)
        let reloaded = JSONFileCardRepository(fileURL: url)
        let reloadedCards = try await reloaded.fetchAll()
        XCTAssertTrue(reloadedCards.isEmpty)
    }

    func testDeleteUnknownThrowsNotFound() async throws {
        let repo = JSONFileCardRepository(fileURL: try tempFileURL())
        let missing = UUID()
        do {
            try await repo.delete(id: missing)
            XCTFail("Expected notFound")
        } catch let error as CardRepositoryError {
            XCTAssertEqual(error, .notFound(missing))
        }
    }

    func testSearchAndTagFilters() async throws {
        let url = try tempFileURL()
        let repo = JSONFileCardRepository(fileURL: url)
        try await repo.save(TestSupport.card(name: "王建国", company: "华诚科技", tags: ["客户"]))
        try await repo.save(TestSupport.card(name: "李芳", company: "晨光信息", tags: ["会议"]))

        let search = try await repo.search(query: "华诚")
        XCTAssertEqual(search.map(\.name), ["王建国"])

        let tagged = try await repo.cards(taggedWith: "客户")
        XCTAssertEqual(tagged.map(\.name), ["王建国"])
    }

    func testCorruptFileFallsBackToEmpty() async throws {
        let url = try tempFileURL()
        try Data("not valid json".utf8).write(to: url)
        let repo = JSONFileCardRepository(fileURL: url)
        let cards = try await repo.fetchAll()
        XCTAssertTrue(cards.isEmpty)
    }

    func testDeleteAlsoRemovesReferencedImages() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("JSONFileCardRepositoryImages-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let fileURL = dir.appendingPathComponent("cards.json")
        let imageStore = CardImageStore(directory: dir.appendingPathComponent("images", isDirectory: true))

        var card = TestSupport.card()
        card.originalImageFileName = "original.png"
        card.processedImageFileName = "processed.png"
        try imageStore.save(CardImageStoreTests.makeTestImage(), name: "original.png")
        try imageStore.save(CardImageStoreTests.makeTestImage(), name: "processed.png")

        let repo = JSONFileCardRepository(fileURL: fileURL, imageStore: imageStore)
        try await repo.save(card)
        try await repo.delete(id: card.id)

        XCTAssertFalse(FileManager.default.fileExists(atPath: imageStore.url(for: "original.png").path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: imageStore.url(for: "processed.png").path))
    }
}
