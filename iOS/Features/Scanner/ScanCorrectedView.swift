import SwiftUI

/// Corrected image result plus the raw OCR preview. Field extraction arrives
/// in R5; retake pops back to the capture entry.
struct ScanCorrectedView: View {
    let image: SendableCGImage
    let ocr: OcrResult?
    let onRetake: () -> Void

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 16) {
                Image(decorative: image.image, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: proxy.size.height * 0.45)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                Text(noticeText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("correctedNotice")
                if let preview = rawPreview {
                    ScrollView {
                        Text(preview)
                            .font(.system(.caption, design: .monospaced))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                            .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                            .accessibilityIdentifier("ocrRawText")
                    }
                    .frame(maxHeight: 160)
                }
                Button("重拍 / 重新选择") {
                    onRetake()
                }
                .accessibilityIdentifier("retakeButton")
                .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
        }
        .navigationTitle("矫正结果")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var noticeText: String {
        guard let ocr, !ocr.isEmpty else { return "未识别到文字" }
        return "矫正完成，已识别 \(ocr.lines.count) 行文字"
    }

    private var rawPreview: String? {
        guard let ocr, !ocr.isEmpty else { return nil }
        let lines = ocr.recognizedText.split(separator: "\n", omittingEmptySubsequences: false)
        guard lines.count > 8 else { return ocr.recognizedText }
        return lines.prefix(8).joined(separator: "\n") + "\n…"
    }
}
