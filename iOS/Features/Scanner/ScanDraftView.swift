import SwiftUI

/// Draft state after an image is captured or imported. Detection and correction
/// arrive in R3; nothing is persisted here.
struct ScanDraftView: View {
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
                Text("已获取图像，检测与矫正将在 R3 接入")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("draftNotice")
                Button("重拍 / 重新选择") {
                    onRetake()
                }
                .accessibilityIdentifier("retakeButton")
                .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
        }
        .navigationTitle("图像草稿")
        .navigationBarTitleDisplayMode(.inline)
    }
}
