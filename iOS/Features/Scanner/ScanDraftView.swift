import SwiftUI

/// Draft state after an image is captured or imported: detect the card quad,
/// optionally adjust corners, correct the perspective, then recognize text.
/// Nothing is persisted here.
struct ScanDraftView: View {
    let image: SendableCGImage
    let scanFlow: ScanFlowDependencies
    let onRetake: () -> Void
    let onSaved: () -> Void

    @State private var phase: Phase = .detecting
    @State private var taskToken = UUID()
    @State private var isAdjustPresented = false
    @State private var correctedImage: SendableCGImage?
    @State private var ocrResult: OcrResult?
    @State private var extractionResult: FieldExtractionResult?
    @State private var autoRotatedDegrees = 0
    @State private var isConfirmPresented = false

    private enum Phase {
        case detecting
        case detected(NormalizedQuad)
        case missed
        case correcting
        case recognizing
        case recognized(Int)
        case ocrFailed
    }

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 16) {
                imageArea(imageHeight: proxy.size.height * 0.6)
                notice
                actions
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
        }
        .navigationTitle("图像草稿")
        .navigationBarTitleDisplayMode(.inline)
        .task { await runDetection() }
        .navigationDestination(isPresented: $isAdjustPresented) {
            QuadAdjustView(
                image: image,
                initialQuad: currentQuad,
                onConfirm: { newQuad in
                    phase = .detected(newQuad)
                    isAdjustPresented = false
                },
                onCancel: {
                    isAdjustPresented = false
                }
            )
        }
        .navigationDestination(isPresented: $isConfirmPresented) {
            if let correctedImage, let ocrResult, let extractionResult {
                CardConfirmView(
                    originalImage: image,
                    correctedImage: correctedImage,
                    ocr: ocrResult,
                    extraction: extractionResult,
                    repository: scanFlow.repository,
                    imageStore: scanFlow.imageStore,
                    clock: scanFlow.clock,
                    identifier: scanFlow.identifier,
                    autoRotatedDegrees: autoRotatedDegrees,
                    onSaved: onSaved,
                    onCancel: { isConfirmPresented = false }
                )
            }
        }
    }

    private func imageArea(imageHeight: CGFloat) -> some View {
        Image(decorative: image.image, scale: 1)
            .resizable()
            .scaledToFit()
            .frame(maxHeight: imageHeight)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay {
                GeometryReader { imageGeo in
                    if case let .detected(quad) = phase {
                        let rect = fittedRect(in: imageGeo.size)
                        Path { path in
                            path.move(to: viewPoint(quad.topLeft, in: rect))
                            path.addLine(to: viewPoint(quad.topRight, in: rect))
                            path.addLine(to: viewPoint(quad.bottomRight, in: rect))
                            path.addLine(to: viewPoint(quad.bottomLeft, in: rect))
                            path.closeSubpath()
                        }
                        .stroke(Color.accentColor, lineWidth: 2)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("名片区域")
                        .accessibilityIdentifier("quadOverlay")
                    }
                }
            }
    }

    private var notice: some View {
        Text(noticeText)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .accessibilityIdentifier("draftNotice")
    }

    private var noticeText: String {
        switch phase {
        case .detecting:
            return "正在检测名片区域…"
        case .detected:
            return "已检测到名片区域"
        case .missed:
            return "未检测到名片区域"
        case .correcting:
            return "正在矫正…"
        case .recognizing:
            return "正在识别文字…"
        case .recognized(let count):
            return "已识别 \(count) 行文字"
        case .ocrFailed:
            return "文字识别失败，可重试"
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            switch phase {
            case .detecting, .correcting, .recognizing, .recognized:
                ProgressView()
                    .controlSize(.small)
            case .detected:
                HStack(spacing: 12) {
                    Button("调整四角") {
                        isAdjustPresented = true
                    }
                    .accessibilityIdentifier("adjustQuadButton")
                    Button("确认矫正") {
                        confirm()
                    }
                    .accessibilityIdentifier("confirmQuadButton")
                    .buttonStyle(.borderedProminent)
                }
            case .missed:
                HStack(spacing: 12) {
                    Button("手动框选") {
                        isAdjustPresented = true
                    }
                    .accessibilityIdentifier("adjustQuadButton")
                    Button("继续用整图") {
                        confirm()
                    }
                    .accessibilityIdentifier("confirmQuadButton")
                    .buttonStyle(.borderedProminent)
                }
            case .ocrFailed:
                Button("重试识别") {
                    retryOcr()
                }
                .accessibilityIdentifier("retryOcrButton")
                .buttonStyle(.borderedProminent)
            }
            Button("重拍 / 重新选择") {
                onRetake()
            }
            .accessibilityIdentifier("retakeButton")
        }
    }

    private var currentQuad: NormalizedQuad? {
        if case let .detected(quad) = phase {
            return quad
        }
        return nil
    }

    private func runDetection() async {
        let token = UUID()
        taskToken = token
        let quad = await scanFlow.detector.detectQuad(in: image)
        guard taskToken == token else { return }
        phase = quad.map { Phase.detected($0) } ?? .missed
    }

    private func confirm() {
        let quad = currentQuad
        let token = UUID()
        taskToken = token
        phase = .correcting
        Task {
            let corrected = await scanFlow.corrector.correctedImage(image, quad: quad)
            guard taskToken == token else { return }
            phase = .recognizing
            await recognize(corrected, token: token)
        }
    }

    private func retryOcr() {
        guard let corrected = correctedImage else { return }
        let token = UUID()
        taskToken = token
        phase = .recognizing
        Task {
            await recognize(corrected, token: token)
        }
    }

    private func recognize(_ corrected: SendableCGImage, token: UUID) async {
        let prepared = prepareOrientation(corrected)
        do {
            let ocr = try await scanFlow.recognizer.recognizeText(in: prepared.image)
            guard taskToken == token else { return }
            correctedImage = prepared.image
            ocrResult = ocr
            extractionResult = scanFlow.extractor.extract(from: ocr)
            autoRotatedDegrees = prepared.degrees
            phase = .recognized(ocr.lines.count)
            isConfirmPresented = true
        } catch {
            guard taskToken == token else { return }
            correctedImage = prepared.image
            autoRotatedDegrees = prepared.degrees
            phase = .ocrFailed
        }
    }

    /// Runs real orientation detection and physically rotates the image before
    /// OCR. Detection failure falls back to 0° so the scan never stalls.
    private func prepareOrientation(_ corrected: SendableCGImage) -> (image: SendableCGImage, degrees: Int) {
        guard let orientation = try? scanFlow.orientationDetector.detectOrientation(in: corrected.image) else {
            return (corrected, 0)
        }
        let degrees = ((orientation.degrees % 360) + 360) % 360
        guard degrees != 0, degrees % 90 == 0 else {
            return (corrected, 0)
        }
        guard let rotated = try? CardVisionService().rotate(
            corrected.image,
            quarterTurns: degrees / 90
        ) else {
            return (corrected, 0)
        }
        return (SendableCGImage(rotated), degrees)
    }

    private func fittedRect(in size: CGSize) -> CGRect {
        let imageSize = CGSize(width: image.image.width, height: image.image.height)
        guard imageSize.width > 0, imageSize.height > 0,
              size.width > 0, size.height > 0 else {
            return CGRect(origin: .zero, size: size)
        }
        let scale = min(size.width / imageSize.width, size.height / imageSize.height)
        let width = imageSize.width * scale
        let height = imageSize.height * scale
        return CGRect(
            x: (size.width - width) / 2,
            y: (size.height - height) / 2,
            width: width,
            height: height
        )
    }

    private func viewPoint(_ normalized: CGPoint, in rect: CGRect) -> CGPoint {
        CGPoint(
            x: rect.minX + normalized.x * rect.width,
            y: rect.minY + (1 - normalized.y) * rect.height
        )
    }
}
