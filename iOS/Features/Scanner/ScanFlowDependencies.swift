import PhotosUI
import SwiftUI
import UIKit

enum ScanFlowError: Error {
    case imageDecodeFailed
    case ocrUnavailable
}

/// Loads a picked photo into a CGImage; stubbed in UI tests so import works
/// without touching the photo library.
@MainActor
protocol PhotoImporting {
    func loadImage(from item: PhotosPickerItem) async throws -> SendableCGImage
    /// Stub-only fast path when the system picker is bypassed. Defaults to nil.
    func loadSyntheticImage() async throws -> SendableCGImage?
}

extension PhotoImporting {
    func loadSyntheticImage() async throws -> SendableCGImage? { nil }
}

struct PhotosPickerImporter: PhotoImporting {
    @MainActor
    func loadImage(from item: PhotosPickerItem) async throws -> SendableCGImage {
        guard let data = try await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data),
              let cgImage = image.normalizedCGImage else {
            throw ScanFlowError.imageDecodeFailed
        }
        return SendableCGImage(cgImage)
    }
}

struct StubPhotoImporter: PhotoImporting {
    @MainActor
    func loadImage(from item: PhotosPickerItem) async throws -> SendableCGImage {
        SendableCGImage(StubCameraGateway.makeSyntheticCardImage())
    }

    @MainActor
    func loadSyntheticImage() async throws -> SendableCGImage? {
        SendableCGImage(StubCameraGateway.makeSyntheticCardImage())
    }
}

/// Injected dependencies for the capture flow, built once in the composition
/// root from launch arguments.
@MainActor
struct ScanFlowDependencies {
    let cameraGateway: any CameraGateway
    let photoImporter: any PhotoImporting
    let isImportStubbed: Bool
    let detector: any CardDetecting
    let corrector: any CardCorrecting
    let recognizer: any TextRecognizing
    let orientationDetector: any OrientationDetecting
    let extractor: CardFieldExtractor
    let repository: any CardRepository
    let imageStore: CardImageStore
    let clock: any Clock
    let identifier: any Identifier
}
