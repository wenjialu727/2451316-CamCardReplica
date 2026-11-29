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
    /// - Empty input adopts 0°.
    /// - Fast path: 0° wins as soon as its confidence is at or above the threshold.
    /// - Otherwise the highest confidence wins; ties keep the earliest direction
    ///   (deterministic, no randomness, no clock).
    ///
    /// Confidence is the only voting criterion. Geometry-based tie-breaking was
    /// tried in batch 9 and reverted: on C45 Vision returned horizontal-line
    /// ratios `[1, 0, 1, 0]`, i.e. the exact opposite of the truth, and it also
    /// flipped C09/C12/C15 to the wrong direction.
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

    /// Share of recognized lines whose bounding box is wider than tall.
    /// 0 when there are no lines.
    ///
    /// Diagnostic only — never a decision input. Batch 9 measured C45 as
    /// `[1, 0, 1, 0]` (upright-looking in the two wrong directions), so this
    /// signal cannot separate card orientations.
    public static func horizontalRatio(lines: [OcrResult.Line]) -> Double {
        guard !lines.isEmpty else { return 0 }
        let horizontal = lines.reduce(0) { count, line in
            line.normalizedRect.width > line.normalizedRect.height ? count + 1 : count
        }
        return Double(horizontal) / Double(lines.count)
    }

    /// Total number of non-whitespace characters across all lines. Diagnostic
    /// only: a direction that produces more real characters is a better
    /// candidate when confidences saturate.
    public static func recognizeableCharacterCount(lines: [OcrResult.Line]) -> Int {
        lines.reduce(0) { total, line in
            total + line.text.reduce(0) { count, character in
                character.isWhitespace ? count : count + 1
            }
        }
    }

    /// Recognized text joined with `|`, truncated to `limit` characters plus an
    /// ellipsis. Diagnostic only, used in the evaluation report.
    public static func linePreview(lines: [OcrResult.Line], limit: Int = 40) -> String {
        guard !lines.isEmpty else { return "" }
        let joined = lines.map(\.text).joined(separator: "|")
        guard limit > 0, joined.count > limit else { return joined }
        return String(joined.prefix(limit)) + "…"
    }
}
