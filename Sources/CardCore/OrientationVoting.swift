import Foundation

/// Deterministic orientation vote for the scan pipeline (peer review R03).
///
/// Vision measures one average line confidence per quarter turn in the fixed
/// order 0°/90°/180°/270°; this type owns only the decision, so the rule can be
/// unit-tested without Vision and behaves identically on iOS and macOS.
public enum OrientationVoting {
    /// Upright cards whose 0° confidence reaches this value skip the three
    /// extra OCR passes (fast path).
    public static let fastPathThreshold = 0.6

    /// Index (0...3) of the quarter turn the pipeline should adopt.
    ///
    /// - Fast path: 0° wins as soon as its confidence is at or above the threshold.
    /// - Otherwise the highest confidence wins; ties keep the earliest direction
    ///   (deterministic, no randomness, no clock).
    public static func bestQuarterTurns(
        confidences: [Double],
        fastPathThreshold: Double = OrientationVoting.fastPathThreshold
    ) -> Int {
        guard let first = confidences.first else { return 0 }
        if first >= fastPathThreshold { return 0 }

        var bestIndex = 0
        var bestConfidence = first
        for index in confidences.indices.dropFirst() where confidences[index] > bestConfidence {
            bestConfidence = confidences[index]
            bestIndex = index
        }
        return bestIndex
    }
}
