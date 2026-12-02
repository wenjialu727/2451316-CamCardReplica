import CoreGraphics
import Foundation
import ImageIO

/// Persists card images as PNG files inside an images directory.
/// CGImage-based so the same code runs on iOS and macOS (CI).
public struct CardImageStore: Sendable {
    public enum StoreError: Error, Sendable {
        case destinationCreationFailed
        case writeFailed
    }

    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    public func save(_ image: CGImage, name: String) throws {
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        try writePNG(image, to: directory.appendingPathComponent(name))
    }

    public func url(for name: String) -> URL {
        directory.appendingPathComponent(name)
    }

    public func delete(name: String) throws {
        let url = directory.appendingPathComponent(name)
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }

    private func writePNG(_ image: CGImage, to url: URL) throws {
        guard let destination = CGImageDestinationCreateWithURL(
            url as CFURL,
            "public.png" as CFString,
            1,
            nil
        ) else {
            throw StoreError.destinationCreationFailed
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else {
            throw StoreError.writeFailed
        }
    }
}
