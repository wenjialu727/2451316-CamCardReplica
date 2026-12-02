import SwiftUI

/// Corrected image result. OCR arrives in R4; retake pops back to the
/// capture entry.
struct ScanCorrectedView: View {
    let image: SendableCGImage
    let onRetake: () -> Void

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 16) {
                Image(decorative: image.image, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: proxy.size.height * 0.6)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                Text("透视矫正完成，识别将在 R4 接入")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("correctedNotice")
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
}
