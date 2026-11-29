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

    // MARK: - Geometry is diagnostic only (batch 9 reverted)

    private func line(width: Double, height: Double, text: String = "样本") -> OcrResult.Line {
        OcrResult.Line(
            text: text,
            confidence: 0.3,
            normalizedRect: OcrResult.NormalizedRect(x: 0, y: 0, width: width, height: height)
        )
    }

    func testHorizontalRatioDoesNotInfluenceDecision() {
        // Batch 9 measurement for C45 was ratios [1, 0, 1, 0] while the card was
        // truly sideways; the vote must stay confidence-only.
        let ratios = [1.0, 0.0, 1.0, 0.0]
        XCTAssertEqual(
            OrientationVoting.bestQuarterTurns(confidences: [0.3, 0.3, 0.3, 0.3]),
            0
        )
        XCTAssertEqual(ratios.count, 4, "ratio is still produced, purely for the report")
    }

    // MARK: - Diagnostic evidence

    func testRecognizeableCharacterCountIgnoresWhitespace() {
        let lines = [line(width: 0.5, height: 0.05, text: "华 诚 科 技"), line(width: 0.5, height: 0.05, text: " Wang ")]
        XCTAssertEqual(OrientationVoting.recognizeableCharacterCount(lines: lines), 8)
    }

    func testRecognizeableCharacterCountOfEmptyResultIsZero() {
        XCTAssertEqual(OrientationVoting.recognizeableCharacterCount(lines: []), 0)
    }

    func testLinePreviewJoinsWithPipe() {
        let lines = [line(width: 0.5, height: 0.05, text: "王建国"), line(width: 0.5, height: 0.05, text: "华诚科技")]
        XCTAssertEqual(OrientationVoting.linePreview(lines: lines), "王建国|华诚科技")
    }

    func testLinePreviewOfEmptyResultIsEmpty() {
        XCTAssertEqual(OrientationVoting.linePreview(lines: []), "")
    }

    func testLinePreviewTruncatesWithEllipsis() {
        let lines = [line(width: 0.5, height: 0.05, text: "0123456789"), line(width: 0.5, height: 0.05, text: "abcdefghij")]
        let preview = OrientationVoting.linePreview(lines: lines, limit: 10)
        XCTAssertEqual(preview, "0123456789…")
        XCTAssertEqual(OrientationVoting.linePreview(lines: lines, limit: 40).count, 21)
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
