import PhotosUI
import SwiftUI

/// Scan entry point (Feature 2): photo library import is live (W3); camera
/// capture requires a physical device and is wired at the W3 device pass.
/// Import runs the full Vision pipeline (detect → correct → OCR) and shows the
/// raw intermediate result (T05 → T06/T07).
struct ScanEntryView: View {
    @State private var importItem: PhotosPickerItem?
    @State private var processedResult: CardScanPipelineResult?
    @State private var showResult = false
    @State private var isProcessing = false
    @State private var showInfoAlert = false
    @State private var errorMessage: String?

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
                showInfoAlert = true
            } label: {
                Label("拍照识别", systemImage: "camera")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("captureButton")

            if isProcessing {
                ProgressView("识别中…")
            }

            Text("相机拍摄在真机（实验室 iPhone）接入；模拟器请使用相册导入")
                .font(.caption)
                .foregroundStyle(.tertiary)

            Spacer()
        }
        .padding()
        .navigationTitle("扫描名片")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $showResult) {
            if let processedResult {
                ScanResultView(result: processedResult)
            }
        }
        .onChange(of: importItem) { _, item in
            Task { await loadAndProcess(item) }
        }
        .alert("相机不可用", isPresented: $showInfoAlert) {
            Button("好") {}
        } message: {
            Text("相机拍摄需要真机；当前环境请使用相册导入，或在实验室 iPhone 上运行。")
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
        isProcessing = true
        defer { isProcessing = false }
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let cgImage = image.cgImage else {
                throw CardVisionService.ServiceError.imageDecodingFailed
            }
            // Vision is synchronous; dataset-scale images complete quickly.
            // A dedicated queue is a W3-device refinement.
            let result = try CardVisionService().process(cgImage: cgImage)
            processedResult = result
            importItem = nil // allow re-importing the same photo later
            showResult = true
        } catch {
            errorMessage = "识别失败：\(error.localizedDescription)"
        }
    }
}
