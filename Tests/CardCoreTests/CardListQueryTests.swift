import XCTest
@testable import CardCore

@MainActor
final class CardListQueryTests: XCTestCase {

    private func makeSUT(seed: [BusinessCard] = []) -> CardHolderViewModel {
        CardHolderViewModel(repository: InMemoryCardRepository(seed: seed))
    }

    func testEmptyList() async {
        let sut = makeSUT()
        await sut.loadCards()
        XCTAssertTrue(sut.cards.isEmpty)
        XCTAssertTrue(sut.isEmpty)
    }

    func testNonEmptyList() async {
        let sut = makeSUT(seed: [TestSupport.card()])
        await sut.loadCards()
        XCTAssertEqual(sut.cards.count, 1)
        XCTAssertFalse(sut.isEmpty)
    }

    func testAddAndDeleteUpdatesCount() async {
        let sut = makeSUT()
        let card = TestSupport.card()
        await sut.addCard(card)
        XCTAssertEqual(sut.cards.count, 1)
        await sut.deleteCard(id: card.id)
        XCTAssertEqual(sut.cards.count, 0)
        XCTAssertTrue(sut.isEmpty)
    }
}
