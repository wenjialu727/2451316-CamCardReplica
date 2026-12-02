import CoreGraphics
import Foundation
import XCTest
import CardCore
@testable import CardVision

final class OrientationDetectorTests: XCTestCase {

    func testPicksNinetyWhenClearlyHigher() throws {
        let detector = VisionOrientationDetector(
            recognizer: ScriptedOrientationRecognizer(confidences: [0.50, 0.90, 0.50, 0.50])
        )

        let result = try detector.detectOrientation(in: Self.makeImage())

        XCTAssertEqual(result.degrees, 90)
        XCTAssertEqual(result.confidence, 0.90, accuracy: 1e-9)
    }

    func testReturnsZeroWhenAllCandidatesAreSimilar() throws {
        let detector = VisionOrientationDetector(
            recognizer: ScriptedOrientationRecognizer(confidences: [0.80, 0.81, 0.80, 0.79])
        )

        XCTAssertEqual(try detector.detectOrientation(in: Self.makeImage()).degrees, 0)
    }

    func testReturnsZeroWhenGainIsBelowThreshold() throws {
        let detector = VisionOrientationDetector(
            recognizer: ScriptedOrientationRecognizer(confidences: [0.80, 0.85, 0.80, 0.80])
        )

        XCTAssertEqual(try detector.detectOrientation(in: Self.makeImage()).degrees, 0)
    }

    func testStubPassesThroughFixedDegrees() throws {
        let upright = try StubOrientationDetector().detectOrientation(in: Self.makeImage())
        XCTAssertEqual(upright.degrees, 0)

        let rotated = try StubOrientationDetector(degrees: 90).detectOrientation(in: Self.makeImage())
        XCTAssertEqual(rotated.degrees, 90)
    }

    func testUprightImageLatchesToZero() throws {
        let detector = VisionOrientationDetector(
            recognizer: ScriptedOrientationRecognizer(confidences: [0.90, 0.90, 0.90, 0.90])
        )

        XCTAssertEqual(try detector.detectOrientation(in: Self.makeImage()).degrees, 0)
    }

    // MARK: - Helpers

    private static func makeImage(width: Int = 120, height: Int = 80) -> CGImage {
        let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()!
    }
}

/// Returns a programmed confidence for each recognition call, in call order.
/// The detector tries candidates 0°/90°/180°/270° synchronously, so the index
/// maps directly to the candidate being scored.
private final class ScriptedOrientationRecognizer: OrientationRecognizing, @unchecked Sendable {
    private let lock = NSLock()
    private let confidences: [Double]
    private var index = 0

    init(confidences: [Double]) {
        self.confidences = confidences
    }

    func recognizeText(in image: CGImage) throws -> OcrResult {
        lock.lock()
        defer { lock.unlock() }
        let confidence = confidences[min(index, confidences.count - 1)]
        index += 1
        let rect = OcrResult.NormalizedRect(x: 0.1, y: 0.1, width: 0.6, height: 0.1)
        return OcrResult(lines: [
            OcrResult.Line(text: "line-a", confidence: confidence, normalizedRect: rect),
            OcrResult.Line(text: "line-b", confidence: confidence, normalizedRect: rect),
            OcrResult.Line(text: "line-c", confidence: confidence, normalizedRect: rect),
        ])
    }
}
