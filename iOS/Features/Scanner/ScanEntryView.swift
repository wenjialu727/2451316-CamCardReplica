import PhotosUI
import SwiftUI

/// Capture entry (Feature 2): take a photo or import from the library, then
/// hand the image to the draft screen.
struct ScanEntryView: View {
    let scanFlow: ScanFlowDependencies

    @State private var isCameraPresented = false
    @State private var isPickerPresented = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var pendingCameraImage: SendableCGImage?
    @State private var capturedImage: SendableCGImage?
    @State private var isDraftPresented = false
    @State private var importError: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image(systemName: "viewfinder")
                    .font(.system(size: 56))
                    .foregroundStyle(.tint)
                    .padding(.top, 24)
                Text("拍摄或导入名片照片，完成检测与矫正")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Button {
                    isCameraPresented = true
                } label: {
                    Label("拍照识别", systemImage: "camera")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("captureButton")

                Button {
                    handleImportTap()
                } label: {
                    Label("从相册导入", systemImage: "photo.on.rectangle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .accessibilityIdentifier("importButton")

                Group {
                    #if targetEnvironment(simulator)
                    Text("模拟器无摄像头，请使用相册导入")
                        .accessibilityIdentifier("simulatorNotice")
                    #else
                    Text("支持相机拍摄或从相册导入名片")
                    #endif
                }
                .font(.footnote)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)

                if let importError {
                    Text(importError)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            .padding(24)
        }
        .navigationTitle("扫描名片")
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $isCameraPresented) {
            CameraCaptureView(gateway: scanFlow.cameraGateway) { image in
                pendingCameraImage = image
                isCameraPresented = false
            }
        }
        .onChange(of: isCameraPresented) { _, presented in
            guard !presented, let image = pendingCameraImage else { return }
            pendingCameraImage = nil
            showDraft(image)
        }
        .photosPicker(isPresented: $isPickerPresented, selection: $pickerItem, matching: .images)
        .onChange(of: pickerItem) { _, newValue in
            guard let newValue else { return }
            loadPickedItem(newValue)
        }
        .navigationDestination(isPresented: $isDraftPresented) {
            if let capturedImage {
                ScanDraftView(
                    image: capturedImage,
                    detector: scanFlow.detector,
                    corrector: scanFlow.corrector,
                    recognizer: scanFlow.recognizer
                ) {
                    isDraftPresented = false
                    self.capturedImage = nil
                }
            }
        }
    }

    private func handleImportTap() {
        importError = nil
        guard scanFlow.isImportStubbed else {
            isPickerPresented = true
            return
        }
        Task {
            do {
                if let image = try await scanFlow.photoImporter.loadSyntheticImage() {
                    showDraft(image)
                } else {
                    isPickerPresented = true
                }
            } catch {
                importError = "导入图片失败，请重试"
            }
        }
    }

    private func loadPickedItem(_ item: PhotosPickerItem) {
        Task {
            defer { pickerItem = nil }
            do {
                let image = try await scanFlow.photoImporter.loadImage(from: item)
                showDraft(image)
            } catch {
                importError = "导入图片失败，请重试"
            }
        }
    }

    private func showDraft(_ image: SendableCGImage) {
        capturedImage = image
        isDraftPresented = true
    }
}
