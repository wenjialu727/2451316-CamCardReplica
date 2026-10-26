import Foundation

/// Intermediate OCR state (Feature 4, T07): every recognized line with its
/// normalized bounding box and confidence, plus the joined raw text.
/// Deterministic, Codable and Sendable so the pipeline output can be persisted,
/// diffed and fed into the W4 field extractor without touching Vision itself.
public struct OcrResult: Codable, Equatable, Sendable {
    public struct Line: Codable, Equatable, Sendable {
        public var text: String
        public var confidence: Double
        public var normalizedRect: NormalizedRect

        public init(text: String, confidence: Double, normalizedRect: NormalizedRect) {
            self.text = text
            self.confidence = confidence
            self.normalizedRect = normalizedRect
        }
    }

    /// Rectangle in normalized coordinates (0...1, origin bottom-left, matching
    /// Vision's bounding box convention) so geometry stays framework-free.
    public struct NormalizedRect: Codable, Equatable, Sendable {
        public var x: Double
        public var y: Double
        public var width: Double
        public var height: Double

        public init(x: Double, y: Double, width: Double, height: Double) {
            self.x = x
            self.y = y
            self.width = width
            self.height = height
        }
    }

    public var lines: [Line]
    public var sourceImageFileName: String?

    public init(lines: [Line] = [], sourceImageFileName: String? = nil) {
        self.lines = lines
        self.sourceImageFileName = sourceImageFileName
    }

    /// Raw OCR text in reading order (the intermediate state that must be kept
    /// for error analysis per spec 5.4).
    public var recognizedText: String {
        lines.map(\.text).joined(separator: "\n")
    }

    public var isEmpty: Bool {
        lines.isEmpty
    }

    /// Mean confidence of recognized lines; 0 when empty.
    public var averageConfidence: Double {
        guard !lines.isEmpty else { return 0 }
        return lines.reduce(0) { $0 + $1.confidence } / Double(lines.count)
    }
}
