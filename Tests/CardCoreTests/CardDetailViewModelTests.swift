import XCTest
@testable import CardCore

@MainActor
final class CardDetailViewModelTests: XCTestCase {

    private func makeSUT(card: BusinessCard? = nil) -> (sut: CardDetailViewModel, repo: InMemoryCardRepository, card: BusinessCard) {
        let card = card ?? TestSupport.card()
        let repo = InMemoryCardRepository(seed: [card])
        let sut = CardDetailViewModel(card: card, repository: repo)
        return (sut, repo, card)
    }

    func testInitialStateShowsCardFields() {
        let (sut, _, card) = makeSUT()
        XCTAssertEqual(sut.displayName, card.displayName)
        XCTAssertEqual(sut.draftName, card.name)
        XCTAssertFalse(sut.isEditing)
        XCTAssertTrue(sut.sortedTags.isSorted())
    }

    func testManualCorrectionPersistsEdit() async {
        let (sut, repo, _) = makeSUT()
        sut.beginEditing()
        sut.draftName = "王建国（更正）"
        sut.draftCompany = "华诚科技（上海）"
        let saved = await sut.saveDraft()
        XCTAssertTrue(saved)
        XCTAssertFalse(sut.isEditing)
        XCTAssertEqual(sut.card.name, "王建国（更正）")
        XCTAssertEqual(sut.card.company, "华诚科技（上海）")
        let persisted = try? await repo.fetchAll().first
        XCTAssertEqual(persisted?.name, "王建国（更正）")
    }

    func testEditUpdatesCardAndRepository() async {
        let (sut, repo, card) = makeSUT()
        sut.beginEditing()
        sut.draftJobTitle = "高级技术总监"
        sut.draftEmail = "wang.jianguo.new@huacheng-tech.example.com"
        _ = await sut.saveDraft()
        let stored = try? await repo.fetch(id: card.id)
        XCTAssertEqual(stored?.jobTitle, "高级技术总监")
        XCTAssertEqual(stored?.email, "wang.jianguo.new@huacheng-tech.example.com")
    }

    func testCancelEditingKeepsSavedCardUntouched() async {
        let (sut, _, card) = makeSUT()
        sut.beginEditing()
        sut.draftName = "不应保存的名字"
        sut.cancelEditing()
        XCTAssertFalse(sut.isEditing)
        XCTAssertEqual(sut.card.name, card.name)
    }

    func testDraftTrimsWhitespaceOnSave() async {
        let (sut, _, _) = makeSUT()
        sut.beginEditing()
        sut.draftName = "  王建国  "
        _ = await sut.saveDraft()
        XCTAssertEqual(sut.card.name, "王建国")
    }

    func testDeleteCard() async {
        let (sut, repo, card) = makeSUT()
        let deleted = await sut.deleteCard()
        XCTAssertTrue(deleted)
        let stored = try? await repo.fetch(id: card.id)
        XCTAssertNil(stored)
    }

    func testAddTagIsUniqueAndTrimmed() async {
        let (sut, repo, card) = makeSUT()
        let addedFirst = await sut.addTag("会议")
        let addedSecond = await sut.addTag(" 会议 ")
        XCTAssertTrue(addedFirst)
        XCTAssertTrue(addedSecond)
        XCTAssertEqual(sut.card.tags.count, 2) // 客户 + 会议
        let stored = try? await repo.fetch(id: card.id)
        XCTAssertEqual(stored?.tags.count, 2)
    }

    func testRemoveTagCaseInsensitive() async {
        let (sut, _, _) = makeSUT(card: TestSupport.card(tags: ["客户", "会议"]))
        let removed = await sut.removeTag("客户")
        XCTAssertTrue(removed)
        XCTAssertEqual(sut.card.tags, ["会议"])
        let removedMissing = await sut.removeTag("不存在的标签")
        XCTAssertFalse(removedMissing)
    }

    func testSaveFailureSurfacesError() async {
        let card = TestSupport.card()
        let failing = FailingCardRepository()
        let sut = CardDetailViewModel(card: card, repository: failing)
        sut.beginEditing()
        sut.draftName = "新名字"
        let saved = await sut.saveDraft()
        XCTAssertFalse(saved)
        XCTAssertNotNil(sut.errorMessage)
        XCTAssertTrue(sut.isEditing)
    }

    func testCanSaveDraftRejectsEmptyCard() async {
        let (sut, repo, card) = makeSUT()
        sut.beginEditing()
        sut.draftName = "   "
        sut.draftCompany = ""
        XCTAssertFalse(sut.canSaveDraft)

        let saved = await sut.saveDraft()

        XCTAssertFalse(saved)
        XCTAssertNotNil(sut.errorMessage)
        let stored = try? await repo.fetch(id: card.id)
        XCTAssertEqual(stored?.name, card.name)
    }

    func testCanSaveDraftAllowsCompanyOnly() async {
        let (sut, _, _) = makeSUT()
        sut.beginEditing()
        sut.draftName = ""
        XCTAssertTrue(sut.canSaveDraft)

        let saved = await sut.saveDraft()

        XCTAssertTrue(saved)
    }
}

/// Repository that always fails, for error-path coverage.
private final class FailingCardRepository: CardRepository {
    func fetchAll() async throws -> [BusinessCard] { throw CardRepositoryError.notFound(UUID()) }
    func fetch(id: UUID) async throws -> BusinessCard? { nil }
    func save(_ card: BusinessCard) async throws { throw CardRepositoryError.notFound(card.id) }
    func delete(id: UUID) async throws { throw CardRepositoryError.notFound(id) }
    func search(query: String) async throws -> [BusinessCard] { [] }
    func cards(taggedWith tag: String) async throws -> [BusinessCard] { [] }
    func removeTagFromAllCards(_ tag: String) async throws {}
}

private extension Array where Element: Comparable {
    func isSorted() -> Bool {
        zip(self, dropFirst()).allSatisfy { $0 <= $1 }
    }
}
