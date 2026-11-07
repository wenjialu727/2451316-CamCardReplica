import SwiftUI
import UIKit
@preconcurrency import AVFoundation

@MainActor
final class CameraViewModel: NSObject, ObservableObject {
    @Published var capturedImage: CGImage?
    @Published var permissionDenied = false

    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()

    func requestAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .video)
        default:
            return false
        }
    }

    func start() {
        guard !session.isRunning else { return }
        session.beginConfiguration()
        session.sessionPreset = .photo
        if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
           let input = try? AVCaptureDeviceInput(device: device),
           session.canAddInput(input),
           session.canAddOutput(photoOutput) {
            session.addInput(input)
            session.addOutput(photoOutput)
        }
        session.commitConfiguration()
        DispatchQueue.global(qos: .userInitiated).async { [session] in
            session.startRunning()
        }
    }

    func stop() {
        guard session.isRunning else { return }
        DispatchQueue.global(qos: .userInitiated).async { [session] in
            session.stopRunning()
        }
    }

    func capturePhoto() {
        photoOutput.capturePhoto(with: AVCapturePhotoSettings(), delegate: self)
    }
}

extension CameraViewModel: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        guard error == nil,
              let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data),
              let cgImage = image.normalizedCGImage else {
            return
        }
        Task { @MainActor [weak self] in
            self?.capturedImage = cgImage
            self?.stop()
        }
    }
}

private final class CameraPreviewView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
}

private struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> CameraPreviewView {
        let view = CameraPreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: CameraPreviewView, context: Context) {}
}

/// 相机拍摄（Feature 2，M5/M6）：权限请求 → 预览 → 拍摄 → 重拍/确认。
struct CameraCaptureView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var camera = CameraViewModel()
    let onCapture: (CGImage) -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let image = camera.capturedImage {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .ignoresSafeArea()
                VStack {
                    Spacer()
                    HStack(spacing: 20) {
                        Button("重拍") {
                            camera.capturedImage = nil
                            camera.start()
                        }
                            .frame(maxWidth: .infinity)
                        Button("确认使用") { onCapture(image) }
                            .frame(maxWidth: .infinity)
                            .buttonStyle(.borderedProminent)
                    }
                    .padding()
                }
            } else {
                CameraPreview(session: camera.session).ignoresSafeArea()
                VStack {
                    Spacer()
                    HStack {
                        Button("取消", role: .cancel) { dismiss() }
                        Spacer()
                        Button { camera.capturePhoto() } label: {
                            Circle()
                                .fill(.white)
                                .frame(width: 70, height: 70)
                                .overlay(Circle().stroke(Color.gray.opacity(0.5), lineWidth: 4))
                        }
                        .accessibilityIdentifier("shutterButton")
                        Spacer()
                        Button("取消", role: .cancel) { dismiss() }.hidden()
                    }
                    .padding()
                }
            }
        }
        .onAppear {
            Task { await startCamera() }
        }
        .onDisappear {
            camera.stop()
        }
        .alert("无法使用相机", isPresented: $camera.permissionDenied) {
            Button("好") { dismiss() }
        } message: {
            Text("请在系统设置中允许访问相机，或返回使用相册导入。")
        }
    }

    private func startCamera() async {
        if await camera.requestAccess() {
            camera.start()
        } else {
            camera.permissionDenied = true
        }
    }
}

extension UIImage {
    /// 应用 EXIF orientation 后的归一化 CGImage（竖拍照片会被转正）。
    var normalizedCGImage: CGImage? {
        guard let cg = cgImage else { return nil }
        guard imageOrientation != .up else { return cg }
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }.cgImage
    }
}
