// 双编译环境适配：SwiftPM 下 CardCore 是独立 module；Xcode app target 里
// CardCore 源码同 target 编译，不存在 module，必须跳过 import。
#if canImport(CardCore)
import CardCore
#endif
import CoreGraphics

/// Result of orientation detection: only quarter-turn degrees are allowed.
public struct OrientationResult: Equatable, Sendable {
    public let degrees: Int
    public let confidence: Double

    public init(degrees: Int, confidence: Double) {
        self.degrees = degrees
        self.confidence = confidence
    }
}

/// Synchronous OCR hook for orientation scoring. `CardVisionService` already
/// satisfies this exactly, so the detector reuses the existing recognition
/// engine rather than introducing a second one.
public protocol OrientationRecognizing: Sendable {
    func recognizeText(in image: CGImage) throws -> OcrResult
}

extension CardVisionService: OrientationRecognizing {}

/// Real orientation detection for the scan flow (R8.2).
public protocol OrientationDetecting: Sendable {
    func detectOrientation(in image: CGImage) throws -> OrientationResult
}

/// Scores the four quarter-turn candidates by the mean confidence of their top
/// three recognized lines. The upright candidate is only overridden when the
/// best candidate beats it by at least `minimumGain`; otherwise 0° is kept so
/// upright cards are never rotated by noise.
///
/// Geometry-based signals (image aspect ratio, field-hit counts) are explicitly
/// NOT used: they were measured to fail on C45 and other cards.
public struct VisionOrientationDetector: OrientationDetecting {
    /// Minimum confidence gain over 0° required before rotating.
    public static let minimumGain = 0.10

    private let recognizer: any OrientationRecognizing
    private let service = CardVisionService()

    public init(recognizer: any OrientationRecognizing = CardVisionService()) {
        self.recognizer = recognizer
    }

    public func detectOrientation(in image: CGImage) throws -> OrientationResult {
        var scores = [Double](repeating: 0, count: 4)
        for turns in 0..<4 {
            guard let candidate = try? service.rotate(image, quarterTurns: turns),
                  let ocr = try? recognizer.recognizeText(in: candidate) else {
                continue
            }
            scores[turns] = Self.topLineConfidence(ocr)
        }

        let base = scores[0]
        var bestIndex = 0
        var bestScore = base
        for index in 1..<scores.count where scores[index] > bestScore {
            bestScore = scores[index]
            bestIndex = index
        }

        guard bestIndex != 0, bestScore - base >= Self.minimumGain else {
            return OrientationResult(degrees: 0, confidence: base)
        }
        return OrientationResult(degrees: bestIndex * 90, confidence: bestScore)
    }

    /// Mean confidence of the first three lines; 0 when nothing was recognized.
    static func topLineConfidence(_ ocr: OcrResult) -> Double {
        let top = ocr.lines.prefix(3)
        guard !top.isEmpty else { return 0 }
        return top.reduce(0) { $0 + $1.confidence } / Double(top.count)
    }
}

/// Fixed-angle detector for UI tests and previews.
public struct StubOrientationDetector: OrientationDetecting {
    public let result: OrientationResult

    public init(degrees: Int = 0, confidence: Double = 1) {
        self.result = OrientationResult(degrees: degrees, confidence: confidence)
    }

    public func detectOrientation(in image: CGImage) throws -> OrientationResult {
        result
    }
}
