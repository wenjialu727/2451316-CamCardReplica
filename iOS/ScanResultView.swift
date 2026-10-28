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
                    imageThumbnail(result.original, label: "原图")
                    if result.cardRect != nil {
                        imageThumbnail(result.corrected, label: "矫正后")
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

    private func imageThumbnail(_ image: CGImage, label: String) -> some View {
        VStack(spacing: 6) {
            Image(decorative: image, scale: 1)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .frame(height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 10))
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
