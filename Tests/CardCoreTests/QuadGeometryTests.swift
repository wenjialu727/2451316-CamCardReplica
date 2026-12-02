import CoreGraphics
import XCTest
@testable import CardCore

final class QuadGeometryTests: XCTestCase {
    private let standard: QuadPoints = (
        topLeft: CGPoint(x: 0.10, y: 0.90),
        topRight: CGPoint(x: 0.90, y: 0.90),
        bottomLeft: CGPoint(x: 0.10, y: 0.10),
        bottomRight: CGPoint(x: 0.90, y: 0.10)
    )

    func testMoveCornerInsideBoundsKeepsPoint() {
        let result = QuadGeometry.moved(.topLeft, to: CGPoint(x: 0.20, y: 0.80), in: standard)
        XCTAssertEqual(result.topLeft.x, 0.20, accuracy: 0.0001)
        XCTAssertEqual(result.topLeft.y, 0.80, accuracy: 0.0001)
    }

    func testMoveCornerBeyondLeftEdgeClampsToMinimum() {
        let result = QuadGeometry.moved(.topLeft, to: CGPoint(x: -0.40, y: 0.80), in: standard)
        XCTAssertEqual(result.topLeft.x, QuadGeometry.minimumCoordinate, accuracy: 0.0001)
    }

    // Dragging past the top edge is capped by the opposite edge minus the
    // minimum gap (corner-order rule), not by the naked 0.98 bound.
    func testMoveCornerBeyondTopEdgeIsCappedByOppositeEdge() {
        let result = QuadGeometry.moved(.bottomRight, to: CGPoint(x: 0.80, y: 1.60), in: standard)
        XCTAssertEqual(
            result.bottomRight.y,
            standard.topRight.y - QuadGeometry.minimumGap,
            accuracy: 0.0001
        )
    }

    func testNormalizedPointFlipsYAxis() {
        let rect = CGRect(x: 0, y: 0, width: 200, height: 100)
        let point = QuadGeometry.normalizedPoint(from: CGPoint(x: 50, y: 25), in: rect)
        XCTAssertEqual(point.x, 0.25, accuracy: 0.0001)
        XCTAssertEqual(point.y, 0.75, accuracy: 0.0001)
    }

    func testMoveCornerKeepsCornerOrder() {
        let result = QuadGeometry.moved(.topLeft, to: CGPoint(x: 0.95, y: 0.05), in: standard)
        XCTAssertTrue(QuadGeometry.isSimple(result))
        XCTAssertLessThan(result.topLeft.x, result.topRight.x)
        XCTAssertGreaterThan(result.topLeft.y, result.bottomLeft.y)
    }

    func testNormalizedPointMapsViewTopLeftToUpperLeft() {
        let rect = CGRect(x: 10, y: 20, width: 100, height: 50)
        let point = QuadGeometry.normalizedPoint(from: CGPoint(x: 10, y: 20), in: rect)
        XCTAssertEqual(point.x, 0, accuracy: 0.0001)
        XCTAssertEqual(point.y, 1, accuracy: 0.0001)
    }
}
