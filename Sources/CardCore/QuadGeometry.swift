import CoreGraphics

/// Corner identity used when dragging a card quad.
public enum QuadCorner: String, CaseIterable, Sendable {
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight
}

/// Normalized quad corners (0...1, origin bottom-left, matching Vision).
/// A tuple keeps this file free of `NormalizedQuad`, which lives in CardVision
/// (CardVision depends on CardCore, so the dependency cannot be reversed).
public typealias QuadPoints = (
    topLeft: CGPoint,
    topRight: CGPoint,
    bottomLeft: CGPoint,
    bottomRight: CGPoint
)

/// Pure geometry for manual quad adjustment: no UIKit/SwiftUI, unit-testable.
public enum QuadGeometry {
    /// Corners are kept inside this normalized band so the frame stays visible.
    public static let minimumCoordinate: CGFloat = 0.02
    public static let maximumCoordinate: CGFloat = 0.98
    /// Minimum axis gap between neighbouring corners, keeps the quad simple.
    public static let minimumGap: CGFloat = 0.02

    public static func clamped(_ point: CGPoint) -> CGPoint {
        CGPoint(
            x: min(max(point.x, minimumCoordinate), maximumCoordinate),
            y: min(max(point.y, minimumCoordinate), maximumCoordinate)
        )
    }

    /// View coordinates (origin top-left, y down) → normalized (origin
    /// bottom-left, y up). Result is clamped to 0...1 only, so "top-left of the
    /// image" maps to (0, 1).
    public static func normalizedPoint(from viewPoint: CGPoint, in rect: CGRect) -> CGPoint {
        guard rect.width > 0, rect.height > 0 else { return .zero }
        let x = (viewPoint.x - rect.minX) / rect.width
        let y = (viewPoint.y - rect.minY) / rect.height
        return CGPoint(
            x: min(max(x, 0), 1),
            y: min(max(1 - y, 0), 1)
        )
    }

    /// Moves one corner to `point`, clamping into the legal band and keeping
    /// corner ordering (no corner swapping).
    public static func moved(
        _ corner: QuadCorner,
        to point: CGPoint,
        in quad: QuadPoints
    ) -> QuadPoints {
        var target = clamped(point)
        var result = quad

        switch corner {
        case .topLeft:
            target.x = min(target.x, quad.topRight.x - minimumGap)
            target.y = max(target.y, quad.bottomLeft.y + minimumGap)
            result.topLeft = clamped(target)
        case .topRight:
            target.x = max(target.x, quad.topLeft.x + minimumGap)
            target.y = max(target.y, quad.bottomRight.y + minimumGap)
            result.topRight = clamped(target)
        case .bottomLeft:
            target.x = min(target.x, quad.bottomRight.x - minimumGap)
            target.y = min(target.y, quad.topLeft.y - minimumGap)
            result.bottomLeft = clamped(target)
        case .bottomRight:
            target.x = max(target.x, quad.bottomLeft.x + minimumGap)
            target.y = min(target.y, quad.topRight.y - minimumGap)
            result.bottomRight = clamped(target)
        }

        return result
    }

    /// True when corners keep a consistent top/bottom and left/right order.
    public static func isSimple(_ quad: QuadPoints) -> Bool {
        quad.topLeft.x < quad.topRight.x
            && quad.bottomLeft.x < quad.bottomRight.x
            && quad.bottomLeft.y < quad.topLeft.y
            && quad.bottomRight.y < quad.topRight.y
    }
}
