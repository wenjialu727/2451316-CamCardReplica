import XCTest
@testable import CardCore

/// Peer review R03: deterministic orientation vote consumed by the Vision
/// pipeline (0°/90°/180°/270°). The OCR measurement itself lives in CardVision
/// and is exercised by the dataset evaluator; this covers the decision rule.
final class OrientationVotingTests: XCTestCase {

    func testFastPathKeepsUprightWhenConfidenceMeetsThreshold() {
        let chosen = OrientationVoting.bestQuarterTurns(confidences: [0.9, 0.95, 0.99, 0.98])
        XCTAssertEqual(chosen, 0, "0° at or above 0.6 must be adopted without comparison")
    }

    func testFastPathBoundaryIsInclusive() {
        let chosen = OrientationVoting.bestQuarterTurns(confidences: [0.6, 0.99, 0.0, 0.0])
        XCTAssertEqual(chosen, 0, "confidence exactly 0.6 still takes the fast path")
    }

    func testRotatedCardAdoptsHighestConfidence() {
        // Rotated 90°: the upright pass is weak, the 90° pass is strongest.
        let chosen = OrientationVoting.bestQuarterTurns(confidences: [0.31, 0.82, 0.30, 0.28])
        XCTAssertEqual(chosen, 1)
    }

    func testUpsideDownCardAdopts180() {
        let chosen = OrientationVoting.bestQuarterTurns(confidences: [0.2, 0.35, 0.78, 0.4])
        XCTAssertEqual(chosen, 2)
    }

    func testTieKeepsEarliestDirection() {
        let chosen = OrientationVoting.bestQuarterTurns(confidences: [0.4, 0.4, 0.4, 0.4])
        XCTAssertEqual(chosen, 0, "ties keep the earliest direction for determinism")
    }

    func testTieBetweenLaterDirectionsKeepsEarlier() {
        let chosen = OrientationVoting.bestQuarterTurns(confidences: [0.1, 0.5, 0.5, 0.2])
        XCTAssertEqual(chosen, 1)
    }

    func testEmptyInputDefaultsToUpright() {
        XCTAssertEqual(OrientationVoting.bestQuarterTurns(confidences: []), 0)
    }

    func testSingleMeasurementIsReturnedAsIs() {
        XCTAssertEqual(OrientationVoting.bestQuarterTurns(confidences: [0.2]), 0)
    }

    func testCustomThresholdCanDisableFastPath() {
        let chosen = OrientationVoting.bestQuarterTurns(confidences: [0.7, 0.9, 0.1, 0.1], fastPathThreshold: 0.95)
        XCTAssertEqual(chosen, 1, "a higher threshold forces the comparison path")
    }

    // MARK: - Geometry tie-break (C45: every direction sits on the 0.30 floor)

    private func line(width: Double, height: Double) -> OcrResult.Line {
        OcrResult.Line(
            text: "样本",
            confidence: 0.3,
            normalizedRect: OcrResult.NormalizedRect(x: 0, y: 0, width: width, height: height)
        )
    }

    func testNearTieGeometricChallengerWins() {
        let chosen = OrientationVoting.bestQuarterTurns(
            confidences: [0.3, 0.3, 0.3, 0.3],
            horizontalRatios: [0.0, 0.9, 0.0, 0.0]
        )
        XCTAssertEqual(chosen, 1, "confidence tie is broken by horizontal-line geometry")
    }

    func testConfidenceGapOutranksGeometry() {
        // 0.5 - 0.3 = 0.2 > 0.02, so the confidence champion (1) stays.
        let chosen = OrientationVoting.bestQuarterTurns(
            confidences: [0.3, 0.5, 0.3, 0.3],
            horizontalRatios: [0.0, 0.0, 0.9, 0.9]
        )
        XCTAssertEqual(chosen, 1, "a clear confidence lead is never overridden by geometry")
    }

    func testInsufficientRatioGainKeepsChampion() {
        let chosen = OrientationVoting.bestQuarterTurns(
            confidences: [0.3, 0.3, 0.3, 0.3],
            horizontalRatios: [0.3, 0.45, 0.0, 0.0]
        )
        XCTAssertEqual(chosen, 0, "a 0.15 gain is below the 0.20 requirement")
    }

    func testChallengerTiePicksEarliestIndex() {
        let chosen = OrientationVoting.bestQuarterTurns(
            confidences: [0.3, 0.3, 0.3, 0.3],
            horizontalRatios: [0.0, 0.8, 0.8, 0.2]
        )
        XCTAssertEqual(chosen, 1, "equal ratios keep the earliest direction")
    }

    func testEmptyRatiosPreservePureConfidenceRule() {
        XCTAssertEqual(
            OrientationVoting.bestQuarterTurns(confidences: [0.2, 0.5, 0.3, 0.1], horizontalRatios: []),
            1
        )
        XCTAssertEqual(
            OrientationVoting.bestQuarterTurns(confidences: [0.2, 0.5, 0.3, 0.1]),
            1,
            "callers that omit ratios keep the pre-existing behaviour"
        )
    }

    func testAllFloorConfidencesLetGeometryDecide() {
        let chosen = OrientationVoting.bestQuarterTurns(
            confidences: [0.3, 0.3, 0.3, 0.3],
            horizontalRatios: [0.0, 0.0, 0.0, 1.0]
        )
        XCTAssertEqual(chosen, 3, "C45 case: only 270° yields horizontal text lines")
    }

    func testMissingDirectionMeasurementsCountAsZero() {
        let chosen = OrientationVoting.bestQuarterTurns(
            confidences: [0.3, 0.3, 0.3, 0.3],
            horizontalRatios: [0.0, 0.9]
        )
        XCTAssertEqual(chosen, 1, "unmeasured directions must not win by default")
    }

    func testVerticalChampionStaysWhenGainTooSmall() {
        // Champion is itself upright-ish but weak; challenger gain 0.15 < 0.20.
        let chosen = OrientationVoting.bestQuarterTurns(
            confidences: [0.3, 0.3],
            horizontalRatios: [0.1, 0.25]
        )
        XCTAssertEqual(chosen, 0)
    }

    func testGainExactlyAtBoundaryWins() {
        let chosen = OrientationVoting.bestQuarterTurns(
            confidences: [0.3, 0.3],
            horizontalRatios: [0.2, 0.4]
        )
        XCTAssertEqual(chosen, 1, "a gain of exactly 0.20 satisfies the threshold")
    }

    // MARK: - horizontalRatio

    func testHorizontalRatioCountsWideLinesOnly() {
        let lines = [line(width: 0.5, height: 0.05), line(width: 0.4, height: 0.04), line(width: 0.05, height: 0.4)]
        XCTAssertEqual(OrientationVoting.horizontalRatio(lines: lines), 2.0 / 3.0, accuracy: 0.0001)
    }

    func testHorizontalRatioOfEmptyResultIsZero() {
        XCTAssertEqual(OrientationVoting.horizontalRatio(lines: []), 0)
    }

    func testHorizontalRatioOfVerticalTextIsZero() {
        let lines = [line(width: 0.05, height: 0.4), line(width: 0.04, height: 0.5)]
        XCTAssertEqual(OrientationVoting.horizontalRatio(lines: lines), 0)
    }

    func testHorizontalRatioOfSquareBoxIsNotHorizontal() {
        let lines = [line(width: 0.1, height: 0.1)]
        XCTAssertEqual(OrientationVoting.horizontalRatio(lines: lines), 0, "width must strictly exceed height")
    }
}
