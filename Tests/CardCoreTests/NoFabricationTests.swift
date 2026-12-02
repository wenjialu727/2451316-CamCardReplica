import XCTest
@testable import CardCore

final class NoFabricationTests: XCTestCase {
    private let extractor = CardFieldExtractor()

    private func ocr(_ lines: [String]) -> OcrResult {
        OcrResult(lines: lines.map {
            OcrResult.Line(
                text: $0,
                confidence: 0.9,
                normalizedRect: OcrResult.NormalizedRect(x: 0, y: 0, width: 1, height: 0.1)
            )
        })
    }

    func testMissingFieldsStayEmpty() {
        // Card with no website / email / address: none of them may be invented.
        let result = extractor.extract(from: ocr(["华诚科技", "王建国", "技术总监"]))

        XCTAssertEqual(result.card.company, "华诚科技")
        XCTAssertEqual(result.card.name, "王建国")
        XCTAssertEqual(result.card.jobTitle, "技术总监")
        XCTAssertEqual(result.card.website, "")
        XCTAssertEqual(result.card.email, "")
        XCTAssertEqual(result.card.address, "")
        XCTAssertEqual(result.card.mobile, "")
        XCTAssertEqual(result.card.phone, "")
        XCTAssertEqual(result.card.fax, "")
    }

    func testExtractionProducesZeroFabricatedValues() {
        let result = extractor.extract(from: ocr([
            "华诚科技",
            "王建国",
            "技术总监",
            "部门 研发中心",
            "手机 +86-138-0000-1234",
            "邮箱 wang.jianguo@huacheng-tech.example.com",
            "网址 www.huacheng-tech.example.com",
            "地址 上海市浦东新区世纪大道1000号",
        ]))

        // Mirrors the evaluator's fabricated counter: uncorrected values must
        // be findable in their raw line.
        let fabricated = result.fields.filter {
            !$0.corrected && !Normalization.traceable($0.text, in: $0.rawLine)
        }
        XCTAssertEqual(fabricated.count, 0)
        XCTAssertTrue(result.untraceable.isEmpty)
    }

    func testUndeclaredFieldsRemainNilInExtractionCard() {
        // The evaluator maps empty strings to nil; make sure the card itself
        // never carries a placeholder value.
        let result = extractor.extract(from: ocr(["王建国"]))
        for key in FieldKey.allCases where key != .name {
            XCTAssertEqual(result.card[key], "", "\(key.rawValue) should stay empty")
        }
    }
}
