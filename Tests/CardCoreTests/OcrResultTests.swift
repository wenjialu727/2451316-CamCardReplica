import XCTest
@testable import CardCore

final class OcrResultTests: XCTestCase {

    private func line(_ text: String, _ confidence: Double, _ rect: OcrResult.NormalizedRect = .init(x: 0.1, y: 0.2, width: 0.8, height: 0.1)) -> OcrResult.Line {
        OcrResult.Line(text: text, confidence: confidence, normalizedRect: rect)
    }

    func testEmptyResult() {
        let result = OcrResult()
        XCTAssertTrue(result.isEmpty)
        XCTAssertEqual(result.recognizedText, "")
        XCTAssertEqual(result.averageConfidence, 0)
        XCTAssertNil(result.sourceImageFileName)
    }

    func testRecognizedTextJoinsLinesInOrder() {
        let result = OcrResult(lines: [line("华诚科技", 0.99), line("王建国", 0.98), line("+86-138-0000-1234", 0.97)])
        XCTAssertEqual(result.recognizedText, "华诚科技\n王建国\n+86-138-0000-1234")
        XCTAssertFalse(result.isEmpty)
    }

    func testAverageConfidence() {
        let result = OcrResult(lines: [line("a", 0.9), line("b", 0.8), line("c", 1.0)])
        XCTAssertEqual(result.averageConfidence, 0.9, accuracy: 0.0001)
    }

    func testCodableRoundTrip() throws {
        let original = OcrResult(
            lines: [line("中英 Mixed 123", 0.95, .init(x: 0.0, y: 0.5, width: 1.0, height: 0.08))],
            sourceImageFileName: "C31.png"
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(OcrResult.self, from: data)
        XCTAssertEqual(decoded, original)
        XCTAssertEqual(decoded.lines.first?.normalizedRect, original.lines.first?.normalizedRect)
    }

    func testNormalizedRectBoundsArePreserved() {
        let rect = OcrResult.NormalizedRect(x: 0, y: 0, width: 1, height: 1)
        XCTAssertEqual(rect.x, 0)
        XCTAssertEqual(rect.width, 1)
    }
}
