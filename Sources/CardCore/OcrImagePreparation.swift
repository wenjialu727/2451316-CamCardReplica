import Foundation

/// Decides whether a cropped card region is too small for reliable text
/// recognition and by which integer factor it should be redrawn before OCR.
///
/// Vision returns a low-confidence floor (~0.3) for this dataset when glyphs are
/// only a handful of pixels tall, which makes all four quarter turns look alike.
/// Batch 9.2 tests whether a physical upscale separates them.
public enum OcrImagePreparation {
    /// Vision floors equally on every direction while glyphs stay this small.
    /// Raised 400 → 600 for the second experiment round (C45 short side 247 ⇒ 3x).
    public static let minimumShortSide = 600
    /// Upper bound so a tiny crop cannot explode memory or runtime.
    public static let maximumUpscaleFactor = 4

    /// Integer magnification: grows the short side to at least `minimumShortSide`,
    /// clamped to `maximum`. Returns 1 when no upscale is needed.
    public static func upscaleFactor(
        shortSide: Int,
        minimumShortSide: Int = OcrImagePreparation.minimumShortSide,
        maximum: Int = OcrImagePreparation.maximumUpscaleFactor
    ) -> Int {
        guard shortSide > 0, shortSide < minimumShortSide else { return 1 }
        // Ceiling division without floating point drift.
        let needed = (minimumShortSide + shortSide - 1) / shortSide
        return min(max(needed, 1), maximum)
    }
}
