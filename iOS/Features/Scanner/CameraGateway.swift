import CoreGraphics
import UIKit
@preconcurrency import AVFoundation

/// Three-state camera authorization, mapped 1:1 from AVFoundation.
enum CameraAuthorization: Equatable {
    case authorized
    case denied
    case notDetermined
}

enum CameraGatewayError: Error {
    case cameraUnavailable
    case captureFailed
}

/// Camera capability behind a protocol so the capture UI never talks to
/// AVFoundation directly and tests can inject a deterministic stub.
@MainActor
protocol CameraGateway: AnyObject {
    /// False on simulators or devices without a back camera.
    var isCameraAvailable: Bool { get }
    /// Session handed to the preview layer. Stub returns nil.
    var previewSession: AVCaptureSession? { get }
    func requestAccess() async -> CameraAuthorization
    /// `startRunning` / `stopRunning` must not block the main thread.
    func startPreview()
    func stopPreview()
    func capturePhoto() async throws -> SendableCGImage
}

/// Real device implementation: permission mapping, live preview and photo
/// capture bridged to async through `CheckedContinuation`.
@MainActor
final class AVFoundationCameraGateway: NSObject, CameraGateway {
    private let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private var pending: [Int64: CheckedContinuation<SendableCGImage, Error>] = [:]
    private var isConfigured = false

    var isCameraAvailable: Bool {
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil
    }

    var previewSession: AVCaptureSession? { session }

    func requestAccess() async -> CameraAuthorization {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            return .authorized
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            return granted ? .authorized : .denied
        case .denied, .restricted:
            return .denied
        @unknown default:
            return .denied
        }
    }

    func startPreview() {
        guard isCameraAvailable else { return }
        configureIfNeeded()
        let session = self.session
        DispatchQueue.global(qos: .userInitiated).async {
            if !session.isRunning {
                session.startRunning()
            }
        }
    }

    func stopPreview() {
        let session = self.session
        DispatchQueue.global(qos: .userInitiated).async {
            if session.isRunning {
                session.stopRunning()
            }
        }
    }

    func capturePhoto() async throws -> SendableCGImage {
        guard isCameraAvailable else { throw CameraGatewayError.cameraUnavailable }
        return try await withCheckedThrowingContinuation { continuation in
            let settings = AVCapturePhotoSettings()
            pending[settings.uniqueID] = continuation
            photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }

    private func configureIfNeeded() {
        guard !isConfigured else { return }
        isConfigured = true
        session.beginConfiguration()
        session.sessionPreset = .photo
        if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
           let input = try? AVCaptureDeviceInput(device: device),
           session.canAddInput(input) {
            session.addInput(input)
        }
        if session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
        }
        session.commitConfiguration()
    }

    private func finishCapture(id: Int64, data: Data?, error: Error?) {
        guard let continuation = pending.removeValue(forKey: id) else { return }
        if let error {
            continuation.resume(throwing: error)
            return
        }
        guard let data,
              let image = UIImage(data: data),
              let cgImage = image.normalizedCGImage else {
            continuation.resume(throwing: CameraGatewayError.captureFailed)
            return
        }
        continuation.resume(returning: SendableCGImage(cgImage))
    }
}

extension AVFoundationCameraGateway: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        let uniqueID = photo.resolvedSettings.uniqueID
        let data = photo.fileDataRepresentation()
        Task { @MainActor [weak self] in
            self?.finishCapture(id: uniqueID, data: data, error: error)
        }
    }
}

/// Deterministic stand-in used by UI tests: no camera hardware, synthetic card.
@MainActor
final class StubCameraGateway: CameraGateway {
    private let access: CameraAuthorization
    private let available: Bool

    init(access: CameraAuthorization, isAvailable: Bool) {
        self.access = access
        self.available = isAvailable
    }

    var isCameraAvailable: Bool { available }

    var previewSession: AVCaptureSession? { nil }

    func requestAccess() async -> CameraAuthorization { access }

    func startPreview() {}

    func stopPreview() {}

    func capturePhoto() async throws -> SendableCGImage {
        SendableCGImage(Self.makeSyntheticCardImage())
    }

    /// Draws a 900×540 business-card-like image entirely with Core Graphics so
    /// tests never depend on bundled assets.
    nonisolated static func makeSyntheticCardImage() -> CGImage {
        let width = 900
        let height = 540
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            preconditionFailure("synthetic card bitmap context could not be created")
        }

        context.setFillColor(UIColor.white.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))

        context.setFillColor(UIColor(white: 0.15, alpha: 1).cgColor)
        context.fill(CGRect(x: 48, y: height - 128, width: 260, height: 40))

        context.setFillColor(UIColor(white: 0.55, alpha: 1).cgColor)
        var y = height - 210
        for _ in 0..<6 {
            context.fill(CGRect(x: 48, y: y, width: 420, height: 22))
            y -= 46
        }

        guard let image = context.makeImage() else {
            preconditionFailure("synthetic card image could not be rendered")
        }
        return image
    }
}

extension UIImage {
    /// CGImage with EXIF orientation applied (portrait shots come out upright).
    var normalizedCGImage: CGImage? {
        guard let cgImage else { return nil }
        guard imageOrientation != .up else { return cgImage }
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }.cgImage
    }
}
