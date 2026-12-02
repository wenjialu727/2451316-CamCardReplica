import CoreGraphics

/// Optional pre-processing before OCR. Default is `.none`; the upscale policy
/// exists for later batches and is not wired into the app or the evaluator yet
/// (upscaling changed extraction recall in the batch 9.2 experiments).
public struct OcrImagePreparation: Sendable {
    public enum Policy: Sendable, Equatable {
        case none
        case upscale(maxDimension: Int)
    }

    public enum PreparationError: Error, Equatable {
        case contextCreationFailed
        case renderFailed
    }

    public let policy: Policy

    public init(policy: Policy = .none) {
        self.policy = policy
    }

    /// Target size for the policy. `.none` and degenerate sizes return the
    /// input unchanged; `.upscale` only grows images whose longest side is
    /// below `maxDimension`.
    public func targetSize(for size: CGSize) -> CGSize {
        guard size.width > 0, size.height > 0 else { return size }
        guard case let .upscale(maxDimension) = policy, maxDimension > 0 else { return size }
        let longest = max(size.width, size.height)
        guard longest < CGFloat(maxDimension) else { return size }
        let scale = CGFloat(maxDimension) / longest
        return CGSize(
            width: (size.width * scale).rounded(),
            height: (size.height * scale).rounded()
        )
    }

    /// Returns the same instance for `.none`; otherwise redraws at the target
    /// size with high interpolation quality.
    public func prepare(_ image: CGImage) throws -> CGImage {
        guard case .upscale = policy else { return image }
        let current = CGSize(width: image.width, height: image.height)
        let target = targetSize(for: current)
        guard target != current else { return image }

        let width = Int(target.width)
        let height = Int(target.height)
        guard width > 0, height > 0,
              let context = CGContext(
                  data: nil,
                  width: width,
                  height: height,
                  bitsPerComponent: 8,
                  bytesPerRow: 0,
                  space: CGColorSpaceCreateDeviceRGB(),
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
            throw PreparationError.contextCreationFailed
        }
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let output = context.makeImage() else {
            throw PreparationError.renderFailed
        }
        return output
    }
}
