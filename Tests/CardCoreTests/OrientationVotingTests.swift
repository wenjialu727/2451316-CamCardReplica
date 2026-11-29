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
}
