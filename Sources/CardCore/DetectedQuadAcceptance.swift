import CoreGraphics

/// Decides whether a Vision rectangle observation really encloses the card
/// rather than a local text block. Pure and platform-neutral so it is unit
/// testable without Vision.
///
/// Regression context: loosening `minimumSize`/aspect bounds let 37 text-block
/// hypotheses through on the synthetic dataset, and cropping them collapsed OCR
/// recall from 88.32% to 15.81%. A candidate must therefore be both confident
/// and large; otherwise detection reports a miss and the caller keeps the
/// original image (whole-image OCR).
public enum DetectedQuadAcceptance {
    public static let minimumConfidence = 0.8
    /// Quad area as a fraction of the image area (0...1).
    public static let minimumNormalizedArea = 0.2

    public static func accepts(
        corners: [CGPoint],
        confidence: Double,
        minimumConfidence: Double = DetectedQuadAcceptance.minimumConfidence,
        minimumNormalizedArea: Double = DetectedQuadAcceptance.minimumNormalizedArea
    ) -> Bool {
        guard corners.count == 4,
              confidence.isFinite,
              confidence >= minimumConfidence else { return false }
        let area = normalizedArea(of: corners)
        return area.isFinite && area >= minimumNormalizedArea
    }

    /// Shoelace polygon area in normalized image coordinates (corners in order).
    public static func normalizedArea(of corners: [CGPoint]) -> Double {
        guard corners.count >= 3 else { return 0 }
        var sum = 0.0
        for index in corners.indices {
            let current = corners[index]
            let next = corners[(index + 1) % corners.count]
            sum += Double(current.x * next.y - next.x * current.y)
        }
        let area = abs(sum) / 2
        return area.isFinite ? area : 0
    }
}
