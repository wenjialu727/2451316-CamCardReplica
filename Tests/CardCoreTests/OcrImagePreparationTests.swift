import XCTest
@testable import CardCore

final class OcrImagePreparationTests: XCTestCase {

    func testShortSideAtOrAboveMinimumNeedsNoUpscale() {
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 405), 1)
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 400), 1)
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 1200), 1)
    }

    func testJustBelowMinimumDoubles() {
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 399), 2)
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 240), 2)
    }

    func testSmallShortSideHitsMaximum() {
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 133), 4)
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 100), 4)
        // 400 / 90 needs 5, clamped to the 4x ceiling.
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 90), 4)
    }

    func testNonPositiveShortSideFallsBackToNoUpscale() {
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 0), 1)
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: -12), 1)
    }
}
