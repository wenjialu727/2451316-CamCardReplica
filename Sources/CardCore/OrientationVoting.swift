import Foundation

/// Deterministic orientation vote for the scan pipeline (peer review R03).
///
/// Vision measures one average line confidence per quarter turn in the fixed
/// order 0°/90°/180°/270°; this type owns only the decision, so the rule can be
/// unit-tested without Vision and behaves identically on iOS and macOS.
///
/// Confidence alone is not always enough: on low-contrast cards Vision returns
/// its confidence floor (0.30) for every direction (dataset C45), so near-ties
/// are broken by text-line geometry — an upright card yields mostly
/// width > height boxes, a sideways card mostly vertical ones.
public enum OrientationVoting {
    /// Upright cards whose 0° confidence reaches this value skip the three
    /// extra OCR passes (fast path).
    public static let fastPathThreshold = 0.6
    /// Confidence gap at or below which two directions count as a near-tie.
    public static let nearTieTolerance = 0.02
    /// Horizontal-line ratio a challenger must gain over the champion to win.
    public static let minimumRatioGain = 0.20

    /// Index (0...3) of the quarter turn the pipeline should adopt.
    ///
    /// - Fast path: 0° wins as soon as its confidence is at or above the threshold.
    /// - Otherwise the highest confidence wins; ties keep the earliest direction
    ///   (deterministic, no randomness, no clock).
    /// - Near-tie (champion − runner-up ≤ `nearTieTolerance`): a direction whose
    ///   horizontal-line ratio exceeds the champion's by at least
    ///   `minimumRatioGain` replaces it (largest ratio, earliest on ties).
    ///   Passing no `horizontalRatios` keeps the pure-confidence behaviour.
    public static func bestQuarterTurns(
        confidences: [Double],
        horizontalRatios: [Double] = [],
        fastPathThreshold: Double = OrientationVoting.fastPathThreshold,
        nearTieTolerance: Double = OrientationVoting.nearTieTolerance,
        minimumRatioGain: Double = OrientationVoting.minimumRatioGain
    ) -> Int {
        guard let first = confidences.first else { return 0 }
        if first >= fastPathThreshold { return 0 }

        var champion = 0
        for index in confidences.indices.dropFirst() where confidences[index] > confidences[champion] {
            champion = index
        }
        guard !horizontalRatios.isEmpty else { return champion }

        let runnerUp = confidences.indices
            .filter { $0 != champion }
            .map { confidences[$0] }
            .max() ?? confidences[champion]
        guard confidences[champion] - runnerUp <= nearTieTolerance else { return champion }

        func ratio(at index: Int) -> Double {
            index < horizontalRatios.count ? horizontalRatios[index] : 0
        }

        let championRatio = ratio(at: champion)
        let challengers = confidences.indices.filter { index in
            index != champion && ratio(at: index) - championRatio >= minimumRatioGain
        }
        guard let bestChallenger = challengers.first else { return champion }

        var winner = bestChallenger
        for index in challengers.dropFirst() where ratio(at: index) > ratio(at: winner) {
            winner = index
        }
        return winner
    }

    /// Share of recognized lines whose bounding box is wider than tall.
    /// 0 when there are no lines.
    public static func horizontalRatio(lines: [OcrResult.Line]) -> Double {
        guard !lines.isEmpty else { return 0 }
        let horizontal = lines.reduce(0) { count, line in
            line.normalizedRect.width > line.normalizedRect.height ? count + 1 : count
        }
        return Double(horizontal) / Double(lines.count)
    }
}
