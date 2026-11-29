import CoreGraphics
import XCTest
@testable import CardCore

/// Regression for the detection acceptance gate: loosened Vision bounds let
/// text blocks through, cropping them collapsed OCR recall 88%→16%.
final class DetectedQuadAcceptanceTests: XCTestCase {

    private func rect(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) -> [CGPoint] {
        [
            CGPoint(x: x, y: y + height),
            CGPoint(x: x + width, y: y + height),
            CGPoint(x: x + width, y: y),
            CGPoint(x: x, y: y),
        ]
    }

    func testFullFrameCardIsAccepted() {
        XCTAssertTrue(DetectedQuadAcceptance.accepts(corners: rect(x: 0.05, y: 0.1, width: 0.9, height: 0.8), confidence: 0.95))
    }

    func testAreaExactlyAtMinimumIsAccepted() {
        // 0.4 x 0.5 = 0.2 exactly. Deliberately NOT 0.5 x 0.4: with these
        // 0.25/0.75 offsets the shoelace products lose 1 ulp and yield
        // 0.19999999999999998, which is below the 0.2 threshold by design.
        XCTAssertTrue(DetectedQuadAcceptance.accepts(corners: rect(x: 0.25, y: 0.3, width: 0.4, height: 0.5), confidence: 0.9))
    }

    func testSmallTextBlockIsRejected() {
        // 0.35 x 0.08 = 0.028, the failure mode that produced 37 false crops.
        XCTAssertFalse(DetectedQuadAcceptance.accepts(corners: rect(x: 0.1, y: 0.5, width: 0.35, height: 0.08), confidence: 0.99))
    }

    func testAreaJustBelowMinimumIsRejected() {
        // 0.5 x 0.38 = 0.19.
        XCTAssertFalse(DetectedQuadAcceptance.accepts(corners: rect(x: 0.25, y: 0.3, width: 0.5, height: 0.38), confidence: 0.95))
    }

    func testLowConfidenceIsRejectedEvenWhenLarge() {
        XCTAssertFalse(DetectedQuadAcceptance.accepts(corners: rect(x: 0.05, y: 0.05, width: 0.9, height: 0.9), confidence: 0.79))
    }

    func testConfidenceExactlyAtThresholdIsAccepted() {
        XCTAssertTrue(DetectedQuadAcceptance.accepts(corners: rect(x: 0.05, y: 0.05, width: 0.9, height: 0.9), confidence: 0.8))
    }

    func testNonFiniteConfidenceIsRejected() {
        XCTAssertFalse(DetectedQuadAcceptance.accepts(corners: rect(x: 0, y: 0, width: 1, height: 1), confidence: .nan))
    }

    func testWrongCornerCountIsRejected() {
        XCTAssertFalse(DetectedQuadAcceptance.accepts(corners: [CGPoint(x: 0, y: 0)], confidence: 1))
    }

    func testDegenerateQuadHasZeroArea() {
        let collapsed = Array(repeating: CGPoint(x: 0.5, y: 0.5), count: 4)
        XCTAssertEqual(DetectedQuadAcceptance.normalizedArea(of: collapsed), 0)
        XCTAssertFalse(DetectedQuadAcceptance.accepts(corners: collapsed, confidence: 1))
    }

    func testShoelaceAreaOfUnitSquareIsOne() {
        XCTAssertEqual(DetectedQuadAcceptance.normalizedArea(of: rect(x: 0, y: 0, width: 1, height: 1)), 1, accuracy: 0.0001)
    }

    func testShoelaceAreaIgnoresCornerOrderWinding() {
        let clockwise = Array(rect(x: 0.1, y: 0.1, width: 0.5, height: 0.5).reversed())
        XCTAssertEqual(DetectedQuadAcceptance.normalizedArea(of: clockwise), 0.25, accuracy: 0.0001)
    }
}
