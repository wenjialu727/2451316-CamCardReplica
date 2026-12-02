import CoreGraphics
import XCTest
@testable import CardVision

final class OcrImagePreparationTests: XCTestCase {
    func testNonePolicyKeepsSizeAndInstance() throws {
        let image = try XCTUnwrap(Self.makeImage(width: 300, height: 200))
        let preparation = OcrImagePreparation()

        XCTAssertEqual(preparation.targetSize(for: CGSize(width: 300, height: 200)), CGSize(width: 300, height: 200))
        let output = try preparation.prepare(image)
        XCTAssertTrue(output === image)
        XCTAssertEqual(output.width, 300)
        XCTAssertEqual(output.height, 200)
    }

    func testUpscaleGrowsLongestSideToMaximum() throws {
        let image = try XCTUnwrap(Self.makeImage(width: 600, height: 300))
        let preparation = OcrImagePreparation(policy: .upscale(maxDimension: 1200))

        let target = preparation.targetSize(for: CGSize(width: 600, height: 300))
        XCTAssertEqual(max(target.width, target.height), 1200, accuracy: 0.5)
        XCTAssertEqual(target.width / target.height, 2, accuracy: 0.01)

        let output = try preparation.prepare(image)
        XCTAssertEqual(max(output.width, output.height), 1200)
    }

    func testUpscaleLeavesOversizedImageUnchanged() throws {
        let image = try XCTUnwrap(Self.makeImage(width: 2000, height: 1000))
        let preparation = OcrImagePreparation(policy: .upscale(maxDimension: 1200))

        let target = preparation.targetSize(for: CGSize(width: 2000, height: 1000))
        XCTAssertEqual(target, CGSize(width: 2000, height: 1000))

        let output = try preparation.prepare(image)
        XCTAssertTrue(output === image)
    }

    func testDegenerateSizesReturnInput() {
        let preparation = OcrImagePreparation(policy: .upscale(maxDimension: 1200))
        XCTAssertEqual(preparation.targetSize(for: .zero), .zero)
        XCTAssertEqual(preparation.targetSize(for: CGSize(width: 0, height: 400)), CGSize(width: 0, height: 400))
        XCTAssertEqual(preparation.targetSize(for: CGSize(width: 400, height: 0)), CGSize(width: 400, height: 0))
    }

    private static func makeImage(width: Int, height: Int) -> CGImage? {
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }
        context.setFillColor(CGColor(gray: 0.9, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()
    }
}
