import PhotosUI
import SwiftUI

/// Scan entry point (Feature 2): photo library import is live (W3); camera
/// capture requires a physical device and is wired at the W3 device pass.
/// Import runs the full pipeline — detect → correct → OCR (W3) → structured
/// extraction (W4) — and presents the confirmation page (Feature 6, T11)
/// instead of writing anything to the repository automatically.
struct ScanEntryView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var importItem: PhotosPickerItem?
    @State private var processedResult: CardScanPipelineResult?
    @State private var extraction: FieldExtractionResult?
    @State private var showConfirm = false
    @State private var showManualAdjust = false
    @State private var showCamera = false
    @State private var isProcessing = false
    @State private var errorMessage: String?
    @State private var pendingManualImage: CGImage?
    @State private var processingTask: Task<Void, Never>?
    @State private var processingToken = 0

    private let extractor = CardFieldExtractor()

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "viewfinder")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)
            Text("拍摄或导入名片后，将自动完成区域检测、矫正与识别")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            PhotosPicker(selection: $importItem, matching: .images) {
                Label("从相册导入", systemImage: "photo.on.rectangle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("importButton")

            Button {
                showCamera = true
            } label: {
                Label("拍照识别", systemImage: "camera")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("captureButton")

            if isProcessing {
                VStack(spacing: 8) {
                    ProgressView("识别中…")
                    Button("取消识别", role: .cancel) {
                        cancelProcessing()
                    }
                    .accessibilityIdentifier("cancelProcessing")
                }
            }

#if targetEnvironment(simulator)
            Text("模拟器无摄像头，请使用相册导入")
                .font(.caption)
                .foregroundStyle(.tertiary)
#else
            Text("支持相机拍摄或从相册导入名片")
                .font(.caption)
                .foregroundStyle(.tertiary)
#endif

            Spacer()
        }
        .padding()
        .navigationTitle("扫描名片")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $showConfirm) {
            if let processedResult, let extraction {
                ScanConfirmView(result: processedResult, extraction: extraction) {
                    // Saved: pop the confirm page, then this entry page.
                    showConfirm = false
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 400_000_000)
                        dismiss()
                    }
                }
            }
        }
        .fullScreenCover(isPresented: $showManualAdjust) {
            if let image = pendingManualImage {
                NavigationStack {
                    QuadAdjustView(image: image, initialQuad: nil) { quad in
                        applyManualQuad(quad)
                    }
                }
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraCaptureView { cgImage in
                showCamera = false
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 400_000_000)
                    startProcessing(cgImage)
                }
            }
        }
        .onChange(of: importItem) { _, item in
            Task { await loadAndProcess(item) }
        }
        .onAppear {
            // UI-test injection: -uiTestConfirmFlow drives the real confirm
            // flow end to end (review → edit → save → holder) without the
            // system photo picker. Delay one runloop tick so the pushed entry
            // page finishes its transition before we push the confirm page.
            if ProcessInfo.processInfo.arguments.contains("-uiTestConfirmFlow") {
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 300_000_000)
                    injectConfirmFlow()
                }
            }
            if ProcessInfo.processInfo.arguments.contains("-uiTestManualAdjust") {
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 600_000_000)
                    pendingManualImage = Self.placeholderImage()
                    try? await Task.sleep(nanoseconds: 200_000_000)
                    showManualAdjust = true
                }
            }
        }
        .alert("识别失败", isPresented: .init(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("好") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func loadAndProcess(_ item: PhotosPickerItem?) async {
        guard let item, !isProcessing else { return }
        isProcessing = true // decoding happens before the background pipeline starts
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let cgImage = image.normalizedCGImage else {
                throw CardVisionService.ServiceError.imageDecodingFailed
            }
            // Vision is synchronous and blocking; it runs in a detached task so
            // importing a large photo never freezes the UI (peer review R02).
            importItem = nil // allow re-importing the same photo later
            isProcessing = false
            startProcessing(cgImage)
        } catch {
            isProcessing = false
            errorMessage = "识别失败：\(error.localizedDescription)"
        }
    }

    /// 对一张名片图片执行「检测 → 矫正 → 方向纠正 → OCR」，检测失败时进入手动框选（M7）。
    /// 全部识别工作在后台执行，主线程只负责状态切换；支持中途取消。
    private func startProcessing(_ cgImage: CGImage) {
        guard !isProcessing else { return }
        isProcessing = true
        errorMessage = nil
        processingToken += 1
        let token = processingToken

        processingTask = Task { @MainActor in
            do {
                let result = try await CardVisionService().processAsync(cgImage: cgImage)
                guard token == processingToken, !Task.isCancelled else { return }
                isProcessing = false
                if result.cardRect == nil {
                    pendingManualImage = cgImage
                    showManualAdjust = true
                } else {
                    processedResult = result
                    extraction = extractor.extract(from: result.ocr)
                    showConfirm = true
                }
            } catch {
                guard token == processingToken, !Task.isCancelled else { return }
                isProcessing = false
                errorMessage = "识别失败：\(error.localizedDescription)"
            }
        }
    }

    /// 取消识别：立即回到可重试状态；后台结果到达后因 token 已失效而被丢弃。
    private func cancelProcessing() {
        processingToken += 1
        processingTask?.cancel()
        processingTask = nil
        isProcessing = false
        importItem = nil
    }

    /// 手动框选完成后，按用户调整的四角重新矫正并识别（M7）。
    private func applyManualQuad(_ quad: NormalizedQuad) {
        guard let image = pendingManualImage else { return }
        pendingManualImage = nil
        showManualAdjust = false
        isProcessing = true
        errorMessage = nil
        processingToken += 1
        let token = processingToken

        processingTask = Task { @MainActor in
            do {
                let result = try await CardVisionService().processCroppedAsync(cgImage: image, quad: quad)
                guard token == processingToken, !Task.isCancelled else { return }
                // Let the cover dismissal animation finish before pushing.
                try? await Task.sleep(nanoseconds: 400_000_000)
                guard token == processingToken else { return }
                isProcessing = false
                processedResult = result
                extraction = extractor.extract(from: result.ocr)
                showConfirm = true
            } catch {
                guard token == processingToken, !Task.isCancelled else { return }
                isProcessing = false
                errorMessage = "识别失败：\(error.localizedDescription)"
            }
        }
    }

    // MARK: - UI-test injection (not reachable in production)

    /// Feeds a fixed OCR sample through the real extractor so the confirmation
    /// page exercises the production classification path end to end.
    private func injectConfirmFlow() {
        guard processedResult == nil else { return }
        let ocr = OcrResult(lines: [
            OcrResult.Line(text: "华诚科技", confidence: 0.97, normalizedRect: rect(y: 0.9)),
            OcrResult.Line(text: "王建国", confidence: 0.95, normalizedRect: rect(y: 0.82)),
            OcrResult.Line(text: "技术总监", confidence: 0.93, normalizedRect: rect(y: 0.74)),
            OcrResult.Line(text: "部门 研发中心", confidence: 0.91, normalizedRect: rect(y: 0.66)),
            OcrResult.Line(text: "手机 +86-138-0000-1234", confidence: 0.92, normalizedRect: rect(y: 0.58)),
            OcrResult.Line(text: "邮箱 wang.jianguo@huacheng-tech.example.com", confidence: 0.9, normalizedRect: rect(y: 0.5)),
            OcrResult.Line(text: "网址 www.huacheng-tech.example.com", confidence: 0.89, normalizedRect: rect(y: 0.42)),
            OcrResult.Line(text: "地址 上海市浦东新区世纪大道1000号", confidence: 0.88, normalizedRect: rect(y: 0.34)),
        ])
        let placeholder = Self.placeholderImage()
        let result = CardScanPipelineResult(
            original: placeholder,
            corrected: placeholder,
            ocr: ocr,
            cardRect: nil
        )
        processedResult = result
        extraction = extractor.extract(from: ocr)
        showConfirm = true
    }

    private func rect(y: Double) -> OcrResult.NormalizedRect {
        OcrResult.NormalizedRect(x: 0.05, y: y, width: 0.9, height: 0.05)
    }

    private static func placeholderImage(width: Int = 720, height: Int = 440) -> CGImage {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8,
            bytesPerRow: width * 4, space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            fatalError("cannot create placeholder CGContext")
        }
        context.setFillColor(CGColor(red: 0.88, green: 0.88, blue: 0.90, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        guard let image = context.makeImage() else {
            fatalError("cannot create placeholder image")
        }
        return image
    }
}
