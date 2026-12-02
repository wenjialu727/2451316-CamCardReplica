import XCTest
@testable import CardCore

final class MultiPhoneTests: XCTestCase {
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

    func testTwoMobilesFillBothSlots() {
        let result = extractor.extract(from: ocr([
            "手机 +86-138-0000-1111",
            "手机 +86-139-0000-2222",
        ]))
        XCTAssertEqual(result.card.mobile, "+86-138-0000-1111")
        XCTAssertEqual(result.card.mobile2, "+86-139-0000-2222")
    }

    func testTwoPhonesFillBothSlots() {
        let result = extractor.extract(from: ocr([
            "电话 027-8888-1234",
            "电话 027-8888-5678",
        ]))
        XCTAssertEqual(result.card.phone, "027-8888-1234")
        XCTAssertEqual(result.card.phone2, "027-8888-5678")
    }

    func testThirdMobileIsDroppedWithWarning() {
        let result = extractor.extract(from: ocr([
            "手机 13800001111",
            "手机 13900002222",
            "手机 13700003333",
        ]))
        XCTAssertEqual(result.card.mobile, "13800001111")
        XCTAssertEqual(result.card.mobile2, "13900002222")
        XCTAssertFalse(result.card.mobile2.contains("1370"))
        XCTAssertTrue(
            result.warnings.contains { $0.contains("第三个值") },
            "expected a drop warning, got \(result.warnings)"
        )
    }

    func testFaxLabelDoesNotOverwritePhone() {
        let result = extractor.extract(from: ocr([
            "电话 027-8888-1234",
            "传真 027-8888-9999",
        ]))
        XCTAssertEqual(result.card.phone, "027-8888-1234")
        XCTAssertEqual(result.card.fax, "027-8888-9999")
    }

    func testSingleLineWithTwoNumbersStaysOneField() {
        // Current contract: one line produces at most one value. A labeled line
        // is governed by its label, so both numbers stay in the mobile slot
        // instead of being split into a second slot.
        let result = extractor.extract(from: ocr([
            "手机 +86-138-0000-1111",
            "王建国",
        ]))
        XCTAssertEqual(result.card.mobile, "+86-138-0000-1111")
        XCTAssertEqual(result.card.mobile2, "")
        XCTAssertEqual(result.card.phone, "")
    }
}
