import XCTest
@testable import CardCore

final class ExportOrderingTests: XCTestCase {

    func testCardsSortedByDisplayNameProduceOrderedVCards() {
        let cards = MockCardFactory.previewCards().sorted { $0.displayName < $1.displayName }
        XCTAssertEqual(cards.map(\.displayName), ["Sarah Johnson", "王建国", "罗敏"])

        let vcf = VCardBuilder.vCard(cards)
        var searchStart = vcf.startIndex
        for card in cards {
            let marker = "FN:\(VCardBuilder.escape(card.displayName))"
            guard let range = vcf.range(of: marker, range: searchStart..<vcf.endIndex) else {
                XCTFail("missing \(marker) in VCF")
                return
            }
            searchStart = range.upperBound
        }
    }
}
