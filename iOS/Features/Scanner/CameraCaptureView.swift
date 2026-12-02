import AVFoundation
import SwiftUI
import UIKit

/// Full-screen camera sheet: permission → live preview → shutter → review.
/// All hardware access goes through the injected `CameraGateway`.
struct CameraCaptureView: View {
    @Environment(\.dismiss) private var dismiss

    let gateway: any CameraGateway
    let onCapture: (SendableCGImage) -> Void

    @State private var phase: Phase = .requesting
    @State private var captureFailed = false

    private enum Phase {
        case requesting
        case ready
        case unavailable
        case denied
        case review(SendableCGImage)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            content
            VStack {
                HStack {
                    Button("取消", role: .cancel) {
                        gateway.stopPreview()
                        dismiss()
                    }
                    .accessibilityIdentifier("cancelCapture")
                    .foregroundStyle(.white)
                    Spacer()
                }
                .padding()
                Spacer()
            }
        }
        .task { await prepare() }
        .onDisappear { gateway.stopPreview() }
        .alert("拍摄失败", isPresented: $captureFailed) {
            Button("好", role: .cancel) {}
        } message: {
            Text("未能获取照片，请重试。")
        }
    }

    @ViewBuilder
    private var content: some View {
        switch phase {
        case .requesting:
            ProgressView("正在准备相机…")
                .tint(.white)
                .foregroundStyle(.white)
        case .ready:
            readyContent
        case .unavailable:
            messageBlock(
                title: "当前设备没有可用摄像头",
                detail: "请返回并使用「从相册导入」。",
                showsSettings: false
            )
        case .denied:
            messageBlock(
                title: "相机权限被拒绝",
                detail: "请在系统设置中允许访问相机，或返回使用相册导入。",
                showsSettings: true
            )
        case .review(let image):
            reviewContent(image)
        }
    }

    private var readyContent: some View {
        ZStack {
            if let session = gateway.previewSession {
                CameraPreviewRepresentable(session: session)
                    .ignoresSafeArea()
            }
            VStack {
                Spacer()
                Button {
                    capture()
                } label: {
                    Circle()
                        .fill(.white)
                        .frame(width: 74, height: 74)
                        .overlay(Circle().stroke(Color.gray.opacity(0.5), lineWidth: 4))
                }
                .accessibilityIdentifier("shutterButton")
                .padding(.bottom, 40)
            }
        }
    }

    private func reviewContent(_ image: SendableCGImage) -> some View {
        VStack(spacing: 20) {
            Image(decorative: image.image, scale: 1)
                .resizable()
                .scaledToFit()
                .padding()
            HStack(spacing: 16) {
                Button("重拍") {
                    phase = .ready
                    gateway.startPreview()
                }
                .accessibilityIdentifier("retakeButton")
                Button("使用照片") {
                    gateway.stopPreview()
                    onCapture(image)
                    dismiss()
                }
                .accessibilityIdentifier("usePhotoButton")
                .buttonStyle(.borderedProminent)
            }
            .padding(.bottom, 32)
        }
    }

    private func messageBlock(title: String, detail: String, showsSettings: Bool) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "camera.fill")
                .font(.system(size: 44))
                .foregroundStyle(.white.opacity(0.7))
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            Text(detail)
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.75))
                .multilineTextAlignment(.center)
            if showsSettings {
                Button("前往设置") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .accessibilityIdentifier("openSettingsButton")
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(32)
    }

    private func prepare() async {
        switch await gateway.requestAccess() {
        case .authorized:
            if gateway.isCameraAvailable {
                gateway.startPreview()
                phase = .ready
            } else {
                phase = .unavailable
            }
        case .denied, .notDetermined:
            phase = .denied
        }
    }

    private func capture() {
        Task {
            do {
                let image = try await gateway.capturePhoto()
                phase = .review(image)
            } catch {
                captureFailed = true
            }
        }
    }
}

private final class CameraPreviewUIView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    var previewLayer: AVCaptureVideoPreviewLayer? {
        layer as? AVCaptureVideoPreviewLayer
    }
}

private struct CameraPreviewRepresentable: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> CameraPreviewUIView {
        let view = CameraPreviewUIView()
        view.previewLayer?.session = session
        view.previewLayer?.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: CameraPreviewUIView, context: Context) {}
}
