import XCTest
@testable import CardCore

final class CardSearchTests: XCTestCase {

    private var card: BusinessCard {
        TestSupport.card(
            name: "王建国",
            company: "华诚科技",
            jobTitle: "技术总监",
            mobile: "+86-138-0000-1234",
            email: "wang.jianguo@huacheng-tech.example.com"
        )
    }

    func testEmptyQueryMatchesEverything() {
        XCTAssertTrue(CardSearch.matches(card, query: ""))
        XCTAssertTrue(CardSearch.matches(card, query: "   "))
    }

    func testMatchesByName() {
        XCTAssertTrue(CardSearch.matches(card, query: "王建国"))
        XCTAssertTrue(CardSearch.matches(card, query: "建国"))
    }

    func testMatchesByCompany() {
        XCTAssertTrue(CardSearch.matches(card, query: "华诚"))
    }

    func testMatchesByJobTitle() {
        XCTAssertTrue(CardSearch.matches(card, query: "总监"))
    }

    func testMatchesByMobileAndEmail() {
        XCTAssertTrue(CardSearch.matches(card, query: "138-0000"))
        XCTAssertTrue(CardSearch.matches(card, query: "huacheng-tech.example.com"))
    }

    func testIsCaseInsensitive() {
        XCTAssertTrue(CardSearch.matches(card, query: "WANG.JIANGUO"))
        XCTAssertTrue(CardSearch.matches(card, query: "HUACHENG"))
    }

    func testTrimsQuery() {
        XCTAssertTrue(CardSearch.matches(card, query: "  王建国  "))
    }

    func testMultiTokenUsesAndSemantics() {
        XCTAssertTrue(CardSearch.matches(card, query: "华诚 王建国"))
        XCTAssertFalse(CardSearch.matches(card, query: "华诚 不存在的关键词"))
    }

    func testNoMatchReturnsFalse() {
        XCTAssertFalse(CardSearch.matches(card, query: "阿里巴巴"))
    }

    func testTokensSplitOnPunctuation() {
        XCTAssertEqual(CardSearch.tokens(from: "a,b，c。 d"), ["a", "b", "c", "d"])
        XCTAssertEqual(CardSearch.tokens(from: "  "), [])
    }
}
