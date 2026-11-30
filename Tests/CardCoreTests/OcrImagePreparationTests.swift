import XCTest
@testable import CardCore

final class OcrImagePreparationTests: XCTestCase {

    /// 第一轮实验（400 门槛）的边界，显式传入以免受默认常量调整影响。
    private let roundOneMinimum = 400

    func testShortSideAtOrAboveMinimumNeedsNoUpscale() {
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 405, minimumShortSide: roundOneMinimum), 1)
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 400, minimumShortSide: roundOneMinimum), 1)
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 1200, minimumShortSide: roundOneMinimum), 1)
    }

    func testJustBelowMinimumDoubles() {
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 399, minimumShortSide: roundOneMinimum), 2)
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 240, minimumShortSide: roundOneMinimum), 2)
    }

    func testSmallShortSideHitsMaximum() {
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 133, minimumShortSide: roundOneMinimum), 4)
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 100, minimumShortSide: roundOneMinimum), 4)
        // 400 / 90 needs 5, clamped to the 4x ceiling.
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 90, minimumShortSide: roundOneMinimum), 4)
    }

    func testNonPositiveShortSideFallsBackToNoUpscale() {
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 0), 1)
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: -12), 1)
    }

    /// 第二轮实验的默认门槛：C45 矫正图短边 247 应取 3 倍。
    func testDefaultMinimumMatchesSecondRoundAndTriplesC45() {
        XCTAssertEqual(OcrImagePreparation.minimumShortSide, 600)
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 247), 3)
        XCTAssertEqual(OcrImagePreparation.upscaleFactor(shortSide: 600), 1)
    }
}
