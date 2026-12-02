import Foundation

/// Text recognition behind a protocol so the capture flow never touches Vision
/// directly and UI tests can inject deterministic output.
@MainActor
protocol TextRecognizing {
    func recognizeText(in image: SendableCGImage) async throws -> OcrResult
}

struct VisionTextRecognizer: TextRecognizing {
    @MainActor
    func recognizeText(in image: SendableCGImage) async throws -> OcrResult {
        let service = CardVisionService()
        do {
            return try await service.recognizeTextAsync(in: image.image)
        } catch {
            throw ScanFlowError.ocrUnavailable
        }
    }
}

/// Deterministic three-line result for UI tests.
struct StubTextRecognizer: TextRecognizing {
    @MainActor
    func recognizeText(in image: SendableCGImage) async throws -> OcrResult {
        OcrResult(lines: [
            OcrResult.Line(
                text: "华诚科技",
                confidence: 0.95,
                normalizedRect: OcrResult.NormalizedRect(x: 0.10, y: 0.72, width: 0.30, height: 0.08)
            ),
            OcrResult.Line(
                text: "王建国",
                confidence: 0.93,
                normalizedRect: OcrResult.NormalizedRect(x: 0.10, y: 0.58, width: 0.22, height: 0.08)
            ),
            OcrResult.Line(
                text: "13800001234",
                confidence: 0.91,
                normalizedRect: OcrResult.NormalizedRect(x: 0.10, y: 0.44, width: 0.34, height: 0.07)
            ),
        ])
    }
}

/// Always fails, for exercising the retry path.
struct FailingTextRecognizer: TextRecognizing {
    @MainActor
    func recognizeText(in image: SendableCGImage) async throws -> OcrResult {
        throw ScanFlowError.ocrUnavailable
    }
}
