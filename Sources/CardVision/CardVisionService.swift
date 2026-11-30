// 双编译环境适配：
// - SwiftPM（CardVision 独立 module，依赖 CardCore）需要显式 import CardCore；
// - Xcode app target（CardReplica 单 module，CardCore 源码同 target 编译）不存在
//   CardCore module，canImport 为 false 时类型在 CardCore 源码中天然可见。
#if canImport(CardCore)
import CardCore
#endif
import CoreGraphics
import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation
import Vision

/// Normalized card quadrilateral (0...1, origin bottom-left, matching Vision's
/// convention). Lets the manual-adjust UI supply custom corners and keeps the
/// pipeline deterministic without depending on Vision's read-only observation.
public struct NormalizedQuad: Sendable, Equatable {
    public var topLeft: CGPoint
    public var topRight: CGPoint
    public var bottomLeft: CGPoint
    public var bottomRight: CGPoint

    public init(topLeft: CGPoint, topRight: CGPoint, bottomLeft: CGPoint, bottomRight: CGPoint) {
        self.topLeft = topLeft
        self.topRight = topRight
        self.bottomLeft = bottomLeft
        self.bottomRight = bottomRight
    }

    public init(_ rect: VNRectangleObservation) {
        self.init(
            topLeft: rect.topLeft,
            topRight: rect.topRight,
            bottomLeft: rect.bottomLeft,
            bottomRight: rect.bottomRight
        )
    }

    /// Near-full-frame start for manual adjustment (2% inset). Starting at 10%
    /// forced users to zoom the box out before trimming (peer review B2).
    public static let defaultCentered = NormalizedQuad(
        topLeft: CGPoint(x: 0.02, y: 0.98),
        topRight: CGPoint(x: 0.98, y: 0.98),
        bottomLeft: CGPoint(x: 0.02, y: 0.02),
        bottomRight: CGPoint(x: 0.98, y: 0.02)
    )
}

/// CGImage is immutable and safe to read from any thread, but CoreGraphics does
/// not annotate it `Sendable`. Wrapping it lets the blocking Vision pipeline
/// run off the main actor under Swift 6 concurrency checking (peer review R02).
public struct SendableCGImage: @unchecked Sendable {
    public let image: CGImage

    public init(_ image: CGImage) {
        self.image = image
    }
}

/// Vision-based card pipeline (W3, Features 3-4):
///   1. detectCardRect     — VNDetectRectanglesRequest (Feature 3)
///   2. perspectiveCorrect — CIPerspectiveCorrection (Feature 3)
///   3. recognizeText      — VNRecognizeTextRequest, zh-Hans + en-US (Feature 4)
///
/// Engine decision (locked 2026-10-26): iOS Vision is the primary engine; ML Kit
/// is the fallback baseline if the 40-card dataset accuracy is insufficient.
/// Apple documents that Vision does NOT support language correction / customWords
/// for Chinese, so usesLanguageCorrection is disabled and proper-noun correction
/// is deferred to the W4 field-extraction layer (rule/dictionary layer).
///
/// Platform contract: the pipeline is CGImage-based (Foundation/CoreImage/
/// CoreGraphics/Vision only) so the exact same code compiles on iOS and macOS.
/// The macOS build powers the CardDatasetEvaluator CLI, which measures OCR
/// accuracy against the 40-card Ground Truth in CI without an iPhone.
public struct CardVisionService: Sendable {

    public enum ServiceError: Error, Equatable, Sendable {
        case imageDecodingFailed
        case noCardRegionFound
        case textRecognitionFailed
        case rotationFailed
        /// Pre-OCR magnification could not be rendered. Never swallowed: keeping
        /// the original would hide whether the amplifier ran at all.
        case imagePreparationFailed
    }

    public init() {}

    // MARK: - Feature 3: card region detection

    /// Detect the largest plausible card rectangle in the image.
    /// Returns nil when no region meets the aspect/size bounds (caller keeps the
    /// original image and records the miss for error analysis).
    public func detectCardRect(in cgImage: CGImage) throws -> VNRectangleObservation? {
        let request = VNDetectRectanglesRequest()
        // Loosened from 0.4–2.5 / 0.3: cards that fill the frame, portrait cards
        // and mild perspective were being rejected (40/46 misses, peer review B2).
        request.minimumAspectRatio = 0.3   // vertical cards ~0.61, horizontal ~1.64
        request.maximumAspectRatio = 3.0
        request.minimumSize = 0.15
        request.minimumConfidence = 0.8    // reject low-confidence text-block hypotheses
        request.maximumObservations = 1    // deterministic: keep the largest region
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try handler.perform([request])
        guard let observation = request.results?.first else { return nil }
        let corners = [
            observation.topLeft, observation.topRight,
            observation.bottomRight, observation.bottomLeft,
        ]
        // The loosened bounds also admit local text blocks; only a confident,
        // large quad is treated as the card. Otherwise report a miss so the
        // caller falls back to whole-image OCR (recall regression 88%→16%).
        guard DetectedQuadAcceptance.accepts(
            corners: corners,
            confidence: Double(observation.confidence)
        ) else {
            return nil
        }
        return observation
    }

    // MARK: - Feature 3: perspective correction

    /// Warp the detected card quadrilateral into a straight axis-aligned image.
    public func perspectiveCorrect(_ cgImage: CGImage, to rect: VNRectangleObservation) throws -> CGImage {
        try perspectiveCorrect(cgImage, quad: NormalizedQuad(rect))
    }

    /// Warp an arbitrary quadrilateral into a straight axis-aligned image.
    public func perspectiveCorrect(_ cgImage: CGImage, quad: NormalizedQuad) throws -> CGImage {
        let ci = CIImage(cgImage: cgImage)
        let width = ci.extent.width
        let height = ci.extent.height

        // Vision normalized coords: origin bottom-left, y up — same convention
        // as CIImage, so no flip is needed. CIFilterBuiltins typed properties
        // expect CGPoint in image-pixel space.
        func point(_ v: CGPoint) -> CGPoint {
            CGPoint(x: v.x * width, y: v.y * height)
        }

        let filter = CIFilter.perspectiveCorrection()
        filter.inputImage = ci
        filter.topLeft = point(quad.topLeft)
        filter.topRight = point(quad.topRight)
        filter.bottomLeft = point(quad.bottomLeft)
        filter.bottomRight = point(quad.bottomRight)

        guard let output = filter.outputImage else { throw ServiceError.noCardRegionFound }
        let context = CIContext(options: [.useSoftwareRenderer: false])
        guard let outCG = context.createCGImage(output, from: output.extent) else {
            throw ServiceError.noCardRegionFound
        }
        return outCG
    }

    /// Rotate the image by whole quarter turns (clockwise), physically redrawing
    /// pixels with CoreGraphics.
    ///
    /// `CIImage.oriented(_:)` rendered through a hardware `CIContext` returned
    /// nil on CI VMs and silently fell back to the upright image, making all
    /// four orientation candidates identical (C45 evidence). This path must not
    /// degrade silently: it throws when a bitmap context cannot be created.
    public func rotate(_ cgImage: CGImage, quarterTurns: Int) throws -> CGImage {
        let turns = ((quarterTurns % 4) + 4) % 4
        guard turns != 0 else { return cgImage }

        let width = cgImage.width
        let height = cgImage.height
        let swapsAxes = turns % 2 == 1
        let outputWidth = swapsAxes ? height : width
        let outputHeight = swapsAxes ? width : height

        guard let colorSpace = cgImage.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                  data: nil,
                  width: outputWidth,
                  height: outputHeight,
                  bitsPerComponent: 8,
                  bytesPerRow: 0,
                  space: colorSpace,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
            throw ServiceError.rotationFailed
        }
        context.interpolationQuality = .high
        switch turns {
        case 1: // 90° clockwise: original top edge becomes the right edge
            context.translateBy(x: 0, y: CGFloat(outputHeight))
            context.rotate(by: -.pi / 2)
        case 2:
            context.translateBy(x: CGFloat(outputWidth), y: CGFloat(outputHeight))
            context.rotate(by: .pi)
        default: // 270° clockwise: original top edge becomes the left edge
            context.translateBy(x: CGFloat(outputWidth), y: 0)
            context.rotate(by: .pi / 2)
        }
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let rotated = context.makeImage() else { throw ServiceError.rotationFailed }
        return rotated
    }

    // MARK: - Pre-OCR magnification (batch 9.2)

    /// Physically redraw the image at an integer multiple, using the same
    /// CoreGraphics path as `rotate`. Throws instead of returning the original:
    /// a silently skipped upscale would make "amplifier never ran" and
    /// "amplification did not help" indistinguishable in the report.
    public func upscale(_ cgImage: CGImage, factor: Int) throws -> CGImage {
        guard factor > 1 else { return cgImage }
        let width = cgImage.width * factor
        let height = cgImage.height * factor
        guard let colorSpace = cgImage.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                  data: nil,
                  width: width,
                  height: height,
                  bitsPerComponent: 8,
                  bytesPerRow: 0,
                  space: colorSpace,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
            throw ServiceError.imagePreparationFailed
        }
        context.interpolationQuality = .high
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let scaled = context.makeImage() else { throw ServiceError.imagePreparationFailed }
        return scaled
    }

    // MARK: - Feature 3/4: automatic orientation (peer review R03)

    /// Recognizes the (already cropped) card in the best of four quarter turns.
    ///
    /// Fast path: when 0° reaches the threshold (or yields nothing) it is adopted
    /// without further OCR passes. Otherwise 90°/180°/270° are measured and the
    /// decision is delegated to `OrientationVoting` (deterministic ties).
    /// - Returns: chosen image/OCR, applied quarter turns, per-direction average
    ///   confidences (the only voting input) and per-direction diagnostic
    ///   evidence (characters, structural field hits, text preview). The fast
    ///   path records only the 0° measurement, like `orientationConfidences`.
    public func recognizeBestOrientation(
        in cgImage: CGImage,
        fastPathThreshold: Double = OrientationVoting.fastPathThreshold
    ) throws -> (
        image: CGImage,
        ocr: OcrResult,
        quarterTurns: Int,
        confidences: [Double],
        ratios: [Double],
        characterCounts: [Int],
        fieldMatchCounts: [Int],
        previews: [String],
        upscaleFactor: Int
    ) {
        // Tiny crops make Vision floor every direction at the same confidence, so
        // the vote has nothing to separate. Recognition -- and only recognition --
        // runs on a magnified copy; the returned display image stays at original
        // scale so the UI framing and historical screenshots do not change.
        let factor = OcrImagePreparation.upscaleFactor(
            shortSide: min(cgImage.width, cgImage.height)
        )
        let recognitionImage = try upscale(cgImage, factor: factor)

        let base = try recognizeText(in: recognitionImage)
        let baseEvidence = Self.evidence(for: base)
        if base.averageConfidence >= fastPathThreshold || base.isEmpty {
            return (
                cgImage, base, 0,
                [base.averageConfidence],
                [OrientationVoting.horizontalRatio(lines: base.lines)],
                [baseEvidence.characters],
                [baseEvidence.fieldHits],
                [baseEvidence.preview],
                factor
            )
        }

        var images: [CGImage] = [recognitionImage, recognitionImage, recognitionImage, recognitionImage]
        var results: [OcrResult?] = [base, nil, nil, nil]
        var ratios = [OrientationVoting.horizontalRatio(lines: base.lines), 0, 0, 0]
        var characters = [baseEvidence.characters, 0, 0, 0]
        var fieldHits = [baseEvidence.fieldHits, 0, 0, 0]
        var previews = [baseEvidence.preview, "", "", ""]
        for turns in 1...3 {
            // A rotation failure must not be masked as "same image"; skip the
            // direction and let the vote decide on the measured ones.
            guard let rotated = try? rotate(recognitionImage, quarterTurns: turns) else { continue }
            images[turns] = rotated
            guard let ocr = try? recognizeText(in: rotated) else { continue }
            results[turns] = ocr
            let evidence = Self.evidence(for: ocr)
            ratios[turns] = OrientationVoting.horizontalRatio(lines: ocr.lines)
            characters[turns] = evidence.characters
            fieldHits[turns] = evidence.fieldHits
            previews[turns] = evidence.preview
        }
        let confidences = results.map { $0?.averageConfidence ?? 0 }
        let chosen = OrientationVoting.bestQuarterTurns(
            confidences: confidences,
            fastPathThreshold: fastPathThreshold
        )
        guard let chosenOCR = results[chosen] else {
            return (cgImage, base, 0, confidences, ratios, characters, fieldHits, previews, factor)
        }
        let displayImage: CGImage
        if factor > 1 {
            // Re-draw the unmagnified crop in the chosen direction: same framing
            // as before this batch, only the pixels fed to OCR got bigger.
            displayImage = try rotate(cgImage, quarterTurns: chosen)
        } else {
            displayImage = images[chosen]
        }
        return (
            displayImage, chosenOCR, chosen,
            confidences, ratios, characters, fieldHits, previews, factor
        )
    }

    /// Diagnostic evidence for one direction: how many non-whitespace characters
    /// came out, how many structural field types the extractor matched, and a
    /// short text preview.
    private static func evidence(for ocr: OcrResult) -> (characters: Int, fieldHits: Int, preview: String) {
        let extraction = CardFieldExtractor().extract(from: ocr)
        let structural: Set<FieldKey> = [.email, .mobile, .phone, .website, .address]
        let hits = structural.reduce(0) { count, key in
            let matched = extraction.fields.contains { $0.key == key && !$0.value.isEmpty }
            return matched ? count + 1 : count
        }
        return (
            OrientationVoting.recognizeableCharacterCount(lines: ocr.lines),
            hits,
            OrientationVoting.linePreview(lines: ocr.lines)
        )
    }

    // MARK: - Async entry points (peer review R02)

    /// Runs the blocking detect → correct → orient → OCR pipeline off the main
    /// actor. `VNImageRequestHandler.perform` is synchronous, so callers on the
    /// UI layer must use this instead of `process(cgImage:)`.
    public func processAsync(cgImage: CGImage) async throws -> CardScanPipelineResult {
        let input = SendableCGImage(cgImage)
        let service = self
        return try await Task.detached(priority: .userInitiated) {
            try service.process(cgImage: input.image)
        }.value
    }

    /// Re-runs the pipeline from a user-supplied quadrilateral (manual region
    /// adjustment / manual box selection), also off the main actor.
    public func processCroppedAsync(cgImage: CGImage, quad: NormalizedQuad) async throws -> CardScanPipelineResult {
        let input = SendableCGImage(cgImage)
        let service = self
        return try await Task.detached(priority: .userInitiated) {
            let corrected = try service.perspectiveCorrect(input.image, quad: quad)
            let oriented = try service.recognizeBestOrientation(in: corrected)
            return CardScanPipelineResult(
                original: input.image,
                corrected: oriented.image,
                ocr: oriented.ocr,
                cardRect: quad,
                appliedQuarterTurns: oriented.quarterTurns,
                orientationConfidences: oriented.confidences,
                orientationHorizontalRatios: oriented.ratios,
                orientationCharacterCounts: oriented.characterCounts,
                orientationFieldMatchCounts: oriented.fieldMatchCounts,
                orientationTextPreviews: oriented.previews,
                recognitionUpscaleFactor: oriented.upscaleFactor
            )
        }.value
    }

    /// Off-main-actor OCR for the confirmation page's manual rotation action.
    public func recognizeTextAsync(in cgImage: CGImage) async throws -> OcrResult {
        let input = SendableCGImage(cgImage)
        let service = self
        return try await Task.detached(priority: .userInitiated) {
            try service.recognizeText(in: input.image)
        }.value
    }

    // MARK: - Feature 4: text recognition

    /// Recognize text with zh-Hans + en-US. The raw line-level result (text,
    /// confidence, normalized box) is the preserved intermediate state (T07).
    public func recognizeText(in cgImage: CGImage) throws -> OcrResult {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["zh-Hans", "en-US"]
        request.usesLanguageCorrection = false // Apple: unsupported for Chinese; uniform behavior
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try handler.perform([request])
        guard let observations = request.results else { throw ServiceError.textRecognitionFailed }

        let lines = observations.compactMap { observation -> OcrResult.Line? in
            guard let candidate = observation.topCandidates(1).first else { return nil }
            let box = observation.boundingBox
            return OcrResult.Line(
                text: candidate.string,
                confidence: Double(candidate.confidence),
                normalizedRect: OcrResult.NormalizedRect(
                    x: Double(box.origin.x),
                    y: Double(box.origin.y),
                    width: Double(box.width),
                    height: Double(box.height)
                )
            )
        }
        return OcrResult(lines: lines)
    }

    // MARK: - Full pipeline

    /// detect → correct → orient → OCR. Every intermediate state is returned so
    /// the UI and the error analysis can inspect what the engine actually saw.
    public func process(cgImage: CGImage) throws -> CardScanPipelineResult {
        let rect = try detectCardRect(in: cgImage)
        let corrected: CGImage
        let quad: NormalizedQuad?
        if let rect {
            quad = NormalizedQuad(rect)
            corrected = try perspectiveCorrect(cgImage, quad: quad!)
        } else {
            quad = nil
            corrected = cgImage // miss recorded by caller via `cardRect == nil`
        }
        let oriented = try recognizeBestOrientation(in: corrected)
        return CardScanPipelineResult(
            original: cgImage,
            corrected: oriented.image,
            ocr: oriented.ocr,
            cardRect: quad,
            appliedQuarterTurns: oriented.quarterTurns,
            orientationConfidences: oriented.confidences,
            orientationHorizontalRatios: oriented.ratios,
            orientationCharacterCounts: oriented.characterCounts,
            orientationFieldMatchCounts: oriented.fieldMatchCounts,
            orientationTextPreviews: oriented.previews,
            recognitionUpscaleFactor: oriented.upscaleFactor
        )
    }
}

/// Deterministic pipeline output: original, corrected and the raw OCR state.
/// Platform-neutral (CGImage-based); the iOS layer wraps for display.
/// `@unchecked Sendable` because CGImage is immutable and read-only here.
public struct CardScanPipelineResult: @unchecked Sendable {
    public let original: CGImage
    public let corrected: CGImage
    public let ocr: OcrResult
    public let cardRect: NormalizedQuad?
    /// Quarter turns chosen by the automatic orientation vote (0 = upright).
    public let appliedQuarterTurns: Int
    /// Measured per-direction average confidences (0°,90°,180°,270°). The fast
    /// path records only the 0° measurement; this is diagnostic evidence for
    /// the evaluator (C45 investigation).
    public let orientationConfidences: [Double]
    /// Measured per-direction horizontal-line ratios (same ordering/shortening
    /// rules as `orientationConfidences`). Diagnostic only: batch 9 showed this
    /// signal is inverted for C45, so it must not drive the vote.
    public let orientationHorizontalRatios: [Double]
    /// Per-direction non-whitespace character counts (diagnostic).
    public let orientationCharacterCounts: [Int]
    /// Per-direction count of structural field types the extractor matched
    /// (email/mobile/phone/website/address), 0...5 (diagnostic).
    public let orientationFieldMatchCounts: [Int]
    /// Per-direction short text preview (diagnostic).
    public let orientationTextPreviews: [String]
    /// Integer magnification applied to the crop before OCR (1 = none).
    /// Diagnostic: records whether the small-region upscale actually ran.
    public let recognitionUpscaleFactor: Int

    public init(
        original: CGImage,
        corrected: CGImage,
        ocr: OcrResult,
        cardRect: NormalizedQuad?,
        appliedQuarterTurns: Int = 0,
        orientationConfidences: [Double] = [],
        orientationHorizontalRatios: [Double] = [],
        orientationCharacterCounts: [Int] = [],
        orientationFieldMatchCounts: [Int] = [],
        orientationTextPreviews: [String] = [],
        recognitionUpscaleFactor: Int = 1
    ) {
        self.original = original
        self.corrected = corrected
        self.ocr = ocr
        self.cardRect = cardRect
        self.appliedQuarterTurns = appliedQuarterTurns
        self.orientationConfidences = orientationConfidences
        self.orientationHorizontalRatios = orientationHorizontalRatios
        self.orientationCharacterCounts = orientationCharacterCounts
        self.orientationFieldMatchCounts = orientationFieldMatchCounts
        self.orientationTextPreviews = orientationTextPreviews
        self.recognitionUpscaleFactor = recognitionUpscaleFactor
    }
}
