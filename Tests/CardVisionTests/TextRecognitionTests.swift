import CoreGraphics
import CoreText
import XCTest
import CardCore
@testable import CardVision

final class TextRecognitionTests: XCTestCase {
    func testRecognizedLinesCarryTextConfidenceAndNormalizedRects() throws {
        let image = try XCTUnwrap(Self.makeTextImage())

        let result = try CardVisionService().recognizeText(in: image)

        XCTAssertFalse(result.lines.isEmpty)
        XCTAssertFalse(result.recognizedText.isEmpty)

        for line in result.lines {
            XCTAssertGreaterThanOrEqual(line.confidence, 0)
            XCTAssertLessThanOrEqual(line.confidence, 1)

            let rect = line.normalizedRect
            XCTAssertGreaterThanOrEqual(rect.x, 0)
            XCTAssertGreaterThanOrEqual(rect.y, 0)
            XCTAssertGreaterThan(rect.width, 0)
            XCTAssertGreaterThan(rect.height, 0)
            XCTAssertLessThanOrEqual(rect.x + rect.width, 1.0001)
            XCTAssertLessThanOrEqual(rect.y + rect.height, 1.0001)
        }

        XCTAssertEqual(
            result.recognizedText,
            result.lines.map(\.text).joined(separator: "\n")
        )

        let mean = result.lines.reduce(0) { $0 + $1.confidence } / Double(result.lines.count)
        XCTAssertEqual(result.averageConfidence, mean, accuracy: 1e-9)

        let joined = result.lines.map(\.text).joined(separator: " ").uppercased()
        XCTAssertTrue(
            joined.contains("ACME") || joined.contains("13800001234"),
            "expected synthetic text to be recognized, got: \(joined)"
        )
    }

    func testOcrResultSurvivesCodableRoundTrip() throws {
        let image = try XCTUnwrap(Self.makeTextImage())
        let result = try CardVisionService().recognizeText(in: image)

        let data = try JSONEncoder().encode(result)
        let decoded = try JSONDecoder().decode(OcrResult.self, from: data)
        XCTAssertEqual(decoded, result)
    }

    // 900×420 white canvas with two large black lines of text.
    private static func makeTextImage() -> CGImage? {
        let width = 900
        let height = 420
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }

        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.setFillColor(CGColor(gray: 0, alpha: 1))

        let font = CTFontCreateWithName("Helvetica-Bold" as CFString, 64, nil)
        draw("ACME CORP", in: context, font: font, x: 60, y: 260)
        draw("13800001234", in: context, font: font, x: 60, y: 110)

        return context.makeImage()
    }

    private static func draw(
        _ text: String,
        in context: CGContext,
        font: CTFont,
        x: CGFloat,
        y: CGFloat
    ) {
        let attributes: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 0, alpha: 1),
        ]
        let attributed = NSAttributedString(string: text, attributes: attributes)
        let line = CTLineCreateWithAttributedString(attributed)
        context.textPosition = CGPoint(x: x, y: y)
        CTLineDraw(line, context)
    }
}
