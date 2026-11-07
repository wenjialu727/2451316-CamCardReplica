import SwiftUI

/// OCR result preview (W3): shows the original, the perspective-corrected card
/// and the raw recognized text with confidence — the Feature 4 intermediate
/// state (T07). Reached from the W4 confirmation page to inspect the raw OCR
/// before the user confirms the structured fields (T08/T11).
struct ScanResultView: View {
    let result: CardScanPipelineResult

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    imageThumbnail(result.original, label: "原图", quad: result.cardRect)
                    if result.cardRect != nil {
                        imageThumbnail(result.corrected, label: "矫正后", quad: nil)
                    } else {
                        placeholderThumbnail("未检测到名片区域")
                    }
                }

                SectionHeader("原始 OCR 输出（中间态）")
                if result.ocr.isEmpty {
                    Text("未识别到文本")
                        .font(.subheadline)
                        .foregroundStyle(.tertiary)
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(result.ocr.lines.enumerated()), id: \.offset) { _, line in
                            HStack(alignment: .firstTextBaseline) {
                                Text(line.text)
                                    .font(.subheadline)
                                Spacer()
                                Text(String(format: "%.2f", line.confidence))
                                    .font(.caption)
                                    .monospacedDigit()
                                    .foregroundStyle(confidenceColor(line.confidence))
                            }
                            .accessibilityIdentifier("ocrLine")
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                Text("此页为识别中间态；返回上一页可修正字段并保存到名片夹")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding()
        }
        .navigationTitle("识别结果")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func imageThumbnail(_ image: CGImage, label: String, quad: NormalizedQuad?) -> some View {
        VStack(spacing: 6) {
            CardImageWithBoundary(image: image, quad: quad, height: 150)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func placeholderThumbnail(_ text: String) -> some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(Color(.secondarySystemBackground))
            .frame(maxWidth: .infinity)
            .frame(height: 150)
            .overlay(Text(text).font(.caption).foregroundStyle(.tertiary))
    }

    private func confidenceColor(_ value: Double) -> Color {
        value >= 0.8 ? .green : (value >= 0.5 ? .orange : .red)
    }
}

private struct SectionHeader: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.headline)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 在名片图上叠加检测到的四边形边框（Feature 3「可视化边界」）。
/// normalized 坐标原点左下，显示时做 y 翻转。
struct CardImageWithBoundary: View {
    let image: CGImage
    let quad: NormalizedQuad?
    let height: CGFloat

    var body: some View {
        GeometryReader { geo in
            let rect = imageRect(in: geo.size)
            ZStack {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)
                if let quad {
                    Path { path in
                        path.move(to: point(quad.topLeft, in: rect))
                        path.addLine(to: point(quad.topRight, in: rect))
                        path.addLine(to: point(quad.bottomRight, in: rect))
                        path.addLine(to: point(quad.bottomLeft, in: rect))
                        path.closeSubpath()
                    }
                    .stroke(Color.accentColor, lineWidth: 2)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func imageRect(in size: CGSize) -> CGRect {
        let imageSize = CGSize(width: image.width, height: image.height)
        guard imageSize.width > 0, imageSize.height > 0 else {
            return CGRect(origin: .zero, size: size)
        }
        let scale = min(size.width / imageSize.width, size.height / imageSize.height)
        let width = imageSize.width * scale
        let height = imageSize.height * scale
        return CGRect(x: (size.width - width) / 2, y: (size.height - height) / 2, width: width, height: height)
    }

    private func point(_ n: CGPoint, in rect: CGRect) -> CGPoint {
        CGPoint(x: rect.minX + n.x * rect.width, y: rect.minY + (1 - n.y) * rect.height)
    }
}
