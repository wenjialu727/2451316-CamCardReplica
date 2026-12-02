import CoreGraphics
import Foundation

/// Detection result handed to the draft screen.
struct ScanDetectionOutcome {
    let quad: NormalizedQuad?
}

@MainActor
protocol CardDetecting {
    func detectQuad(in image: SendableCGImage) async -> NormalizedQuad?
}

@MainActor
protocol CardCorrecting {
    func correctedImage(_ image: SendableCGImage, quad: NormalizedQuad?) async -> SendableCGImage
}

/// Wraps `CardVisionService` so thresholds and acceptance rules stay in one
/// place (CardVision). Vision runs off the main actor.
struct VisionCardDetector: CardDetecting {
    @MainActor
    func detectQuad(in image: SendableCGImage) async -> NormalizedQuad? {
        let service = CardVisionService()
        return await Task.detached(priority: .userInitiated) { () -> NormalizedQuad? in
            do {
                guard let observation = try service.detectCardRect(in: image.image) else {
                    return nil
                }
                return NormalizedQuad(observation)
            } catch {
                return nil
            }
        }.value
    }
}

struct VisionCardCorrector: CardCorrecting {
    @MainActor
    func correctedImage(_ image: SendableCGImage, quad: NormalizedQuad?) async -> SendableCGImage {
        guard let quad else { return image }
        let service = CardVisionService()
        return await Task.detached(priority: .userInitiated) { () -> SendableCGImage in
            do {
                return SendableCGImage(try service.perspectiveCorrect(image.image, quad: quad))
            } catch {
                return image
            }
        }.value
    }
}

/// Deterministic detector for UI tests: `.stubTilted` when asked to detect,
/// `nil` when asked to miss.
struct StubCardDetector: CardDetecting {
    let quad: NormalizedQuad?

    @MainActor
    func detectQuad(in image: SendableCGImage) async -> NormalizedQuad? { quad }
}

struct StubCardCorrector: CardCorrecting {
    @MainActor
    func correctedImage(_ image: SendableCGImage, quad: NormalizedQuad?) async -> SendableCGImage {
        image
    }
}

extension NormalizedQuad {
    /// Mildly tilted quad used by stub detection in UI tests.
    static let stubTilted = NormalizedQuad(
        topLeft: CGPoint(x: 0.08, y: 0.92),
        topRight: CGPoint(x: 0.95, y: 0.88),
        bottomLeft: CGPoint(x: 0.05, y: 0.10),
        bottomRight: CGPoint(x: 0.92, y: 0.06)
    )
}
