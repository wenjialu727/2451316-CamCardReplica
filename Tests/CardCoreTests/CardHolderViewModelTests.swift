import XCTest
@testable import CardCore

@MainActor
final class CardHolderViewModelTests: XCTestCase {

    private func makeSUT(seed: [BusinessCard] = []) -> CardHolderViewModel {
        CardHolderViewModel(repository: InMemoryCardRepository(seed: seed))
    }

    func testInitialStateIsEmpty() {
        let sut = makeSUT()
        XCTAssertTrue(sut.isEmpty)
        XCTAssertTrue(sut.cards.isEmpty)
        XCTAssertNil(sut.errorMessage)
        XCTAssertFalse(sut.isLoading)
    }

    func testLoadCardsPopulatesList() async {
        let sut = makeSUT(seed: MockCardFactory.previewCards())
        await sut.loadCards()
        XCTAssertEqual(sut.cards.count, 3)
        XCTAssertFalse(sut.isEmpty)
        XCTAssertNil(sut.errorMessage)
    }

    func testAddCardAppearsInListImmediately() async {
        let sut = makeSUT()
        let card = TestSupport.card()
        await sut.addCard(card)
        XCTAssertEqual(sut.cards.count, 1)
        XCTAssertEqual(sut.cards.first?.id, card.id)
    }

    func testDeleteCardRemovesFromList() async {
        let card = TestSupport.card()
        let sut = makeSUT(seed: [card])
        await sut.loadCards()
        await sut.deleteCard(id: card.id)
        XCTAssertTrue(sut.isEmpty)
        XCTAssertTrue(sut.cards.isEmpty)
    }

    func testSearchFiltersCards() async {
        let sut = makeSUT(seed: [
            TestSupport.card(name: "王建国", company: "华诚科技"),
            TestSupport.card(name: "李芳", company: "晨光信息"),
        ])
        await sut.loadCards()
        sut.searchText = "华诚"
        XCTAssertEqual(sut.filteredCards.count, 1)
        XCTAssertEqual(sut.filteredCards.first?.name, "王建国")
        sut.searchText = "  "
        XCTAssertEqual(sut.filteredCards.count, 2)
    }

    func testSearchEmptyHolderReturnsEmpty() async {
        let sut = makeSUT()
        await sut.loadCards()
        sut.searchText = "华诚"
        XCTAssertTrue(sut.filteredCards.isEmpty)
    }

    func testTagFilteringAndToggle() async {
        let sut = makeSUT(seed: [
            TestSupport.card(name: "甲", tags: ["客户"]),
            TestSupport.card(name: "乙", tags: ["会议"]),
            TestSupport.card(name: "丙", tags: ["客户", "会议"]),
        ])
        await sut.loadCards()
        XCTAssertEqual(sut.allTags, ["会议", "客户"])

        sut.toggleTag("客户")
        XCTAssertEqual(sut.filteredCards.map(\.name), ["甲", "丙"])

        sut.toggleTag("客户")
        XCTAssertEqual(sut.filteredCards.count, 3)
        XCTAssertNil(sut.selectedTag)
    }

    func testDeleteMissingCardSurfacesError() async {
        let sut = makeSUT()
        await sut.deleteCard(id: UUID())
        XCTAssertNotNil(sut.errorMessage)
    }
}
