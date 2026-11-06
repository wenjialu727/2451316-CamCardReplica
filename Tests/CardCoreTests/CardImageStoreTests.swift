import CoreGraphics
import Foundation
import ImageIO
import XCTest
@testable import CardCore

final class CardImageStoreTests: XCTestCase {

    static func makeTestImage(width: Int = 4, height: Int = 4) -> CGImage {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        let pixels = Data(repeating: 255, count: width * height * 4)
        guard let provider = CGDataProvider(data: pixels as CFData),
              let image = CGImage(
                width: width,
                height: height,
                bitsPerComponent: 8,
                bitsPerPixel: 32,
                bytesPerRow: width * 4,
                space: colorSpace,
                bitmapInfo: bitmapInfo,
                provider: provider,
                decode: nil,
                shouldInterpolate: false,
                intent: .defaultIntent
              ) else {
            fatalError("cannot create test CGImage")
        }
        return image
    }

    private func tempDirectory() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("CardImageStoreTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func testSaveWritesDecodablePNGAndDeleteRemovesIt() throws {
        let store = CardImageStore(directory: try tempDirectory())
        try store.save(Self.makeTestImage(), name: "original.png")

        let url = store.url(for: "original.png")
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))

        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let decoded = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            XCTFail("cannot decode saved PNG")
            return
        }
        XCTAssertEqual(decoded.width, 4)
        XCTAssertEqual(decoded.height, 4)

        try store.delete(name: "original.png")
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
    }

    func testDeleteMissingFileDoesNotThrow() throws {
        let store = CardImageStore(directory: try tempDirectory())
        XCTAssertNoThrow(try store.delete(name: "missing.png"))
    }
}
