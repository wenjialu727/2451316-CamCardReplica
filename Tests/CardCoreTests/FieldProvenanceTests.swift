import XCTest
@testable import CardCore

private struct LeakyRule: ExtractionRule {
    func match(line: String, confidence: Double) -> RuleMatch? {
        RuleMatch(field: .company, value: "凭空公司")
    }
}

final class FieldProvenanceTests: XCTestCase {
    private let extractor = CardFieldExtractor()

    private func line(_ text: String) -> OcrResult.Line {
        OcrResult.Line(
            text: text,
            confidence: 0.9,
            normalizedRect: OcrResult.NormalizedRect(x: 0, y: 0, width: 1, height: 0.1)
        )
    }

    func testSourceLineIndexPointsIntoOriginalLines() {
        // The empty first line must not renumber provenance indices.
        let ocr = OcrResult(lines: [line(""), line("华诚科技"), line("王建国")])
        let result = extractor.extract(from: ocr)

        let company = result.fields.first { $0.field == .company }
        XCTAssertEqual(company?.sourceLineIndex, 1)
        XCTAssertEqual(company?.rawLine, "华诚科技")
        XCTAssertEqual(ocr.lines[company?.sourceLineIndex ?? 0].text, "华诚科技")

        let name = result.fields.first { $0.field == .name }
        XCTAssertEqual(name?.sourceLineIndex, 2)
        XCTAssertEqual(ocr.lines[name?.sourceLineIndex ?? 0].text, "王建国")
    }

    func testEveryUncorrectedValueIsTraceableToItsRawLine() {
        let result = extractor.extract(from: OcrResult(lines: [
            line("华诚科技"),
            line("王建国"),
            line("技术总监"),
            line("手机 +86-138-0000-1234"),
            line("邮箱 wang.jianguo@huacheng-tech.example.com"),
            line("网址 www.huacheng-tech.example.com"),
            line("地址 上海市浦东新区世纪大道1000号"),
        ]))

        XCTAssertFalse(result.fields.isEmpty)
        XCTAssertTrue(result.untraceable.isEmpty)
        for field in result.fields where !field.corrected {
            XCTAssertTrue(
                Normalization.traceable(field.text, in: field.rawLine),
                "\(field.field.rawValue)=\(field.text) not found in \(field.rawLine)"
            )
        }
    }

    func testCorrectedValueKeepsPreCorrectionRawLine() {
        let result = extractor.extract(from: OcrResult(lines: [line("技术总脂")]))

        let jobTitle = result.fields.first { $0.field == .jobTitle }
        XCTAssertEqual(jobTitle?.text, "技术总监")
        XCTAssertEqual(jobTitle?.rawLine, "技术总脂")
        XCTAssertEqual(jobTitle?.corrected, true)
        XCTAssertTrue(result.warnings.contains { $0.contains("技术总脂") })
    }

    func testValueMissingFromSourceLineIsDroppedAndRecorded() {
        let leaky = CardFieldExtractor(rules: [LeakyRule()])
        let result = leaky.extract(from: OcrResult(lines: [line("华诚科技")]))

        XCTAssertEqual(result.fields.count, 0)
        XCTAssertEqual(result.card.company, "")
        XCTAssertEqual(result.untraceable, ["凭空公司"])
        XCTAssertTrue(result.warnings.contains { $0.contains("无法溯源") })
    }
}
