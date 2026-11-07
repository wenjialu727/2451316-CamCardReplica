import SwiftUI

/// 手动框选/调整名片四角点（Feature 3，M7）。normalized 坐标原点左下、y 向上，
/// 与 Vision 约定一致；视图坐标原点左上、y 向下，显示时做 y 翻转。
struct QuadAdjustView: View {
    @Environment(\.dismiss) private var dismiss
    let image: CGImage
    let onConfirm: (NormalizedQuad) -> Void

    @State private var quad: NormalizedQuad

    init(image: CGImage, initialQuad: NormalizedQuad?, onConfirm: @escaping (NormalizedQuad) -> Void) {
        self.image = image
        self.onConfirm = onConfirm
        _quad = State(initialValue: initialQuad ?? .defaultCentered)
    }

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let rect = imageRect(in: size)
            ZStack {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)

                Path { path in
                    path.move(to: viewPoint(quad.topLeft, in: rect))
                    path.addLine(to: viewPoint(quad.topRight, in: rect))
                    path.addLine(to: viewPoint(quad.bottomRight, in: rect))
                    path.addLine(to: viewPoint(quad.bottomLeft, in: rect))
                    path.closeSubpath()
                }
                .stroke(Color.accentColor, lineWidth: 2)

                corner(at: viewPoint(quad.topLeft, in: rect)) { quad.topLeft = normalized($0, in: rect) }
                corner(at: viewPoint(quad.topRight, in: rect)) { quad.topRight = normalized($0, in: rect) }
                corner(at: viewPoint(quad.bottomLeft, in: rect)) { quad.bottomLeft = normalized($0, in: rect) }
                corner(at: viewPoint(quad.bottomRight, in: rect)) { quad.bottomRight = normalized($0, in: rect) }
            }
            .frame(width: size.width, height: size.height)
            .coordinateSpace(name: "quad")
        }
        .overlay(alignment: .top) {
            Text("拖动四角框选名片")
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.regularMaterial, in: Capsule())
                .padding(.top, 8)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HStack(spacing: 12) {
                Button("取消", role: .cancel) { dismiss() }
                    .frame(maxWidth: .infinity)
                Button("重拍") { dismiss() }
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("quadRetake")
                Button("确认") { onConfirm(quad) }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("quadConfirm")
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
            .background(.bar)
        }
        .navigationTitle("调整名片区域")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func corner(at position: CGPoint, update: @escaping (CGPoint) -> Void) -> some View {
        Circle()
            .fill(.white)
            .frame(width: 30, height: 30)
            .overlay(Circle().stroke(Color.accentColor, lineWidth: 2))
            .shadow(radius: 2)
            .position(position)
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named("quad"))
                    .onChanged { update($0.location) }
            )
    }

    private func imageRect(in size: CGSize) -> CGRect {
        let imageSize = CGSize(width: image.width, height: image.height)
        guard imageSize.width > 0, imageSize.height > 0 else {
            return CGRect(origin: .zero, size: size)
        }
        let scale = min(size.width / imageSize.width, size.height / imageSize.height)
        let width = imageSize.width * scale
        let height = imageSize.height * scale
        return CGRect(
            x: (size.width - width) / 2,
            y: (size.height - height) / 2,
            width: width,
            height: height
        )
    }

    private func viewPoint(_ n: CGPoint, in rect: CGRect) -> CGPoint {
        CGPoint(x: rect.minX + n.x * rect.width, y: rect.minY + (1 - n.y) * rect.height)
    }

    private func normalized(_ p: CGPoint, in rect: CGRect) -> CGPoint {
        let x = rect.width > 0 ? (p.x - rect.minX) / rect.width : 0
        let y = rect.height > 0 ? (p.y - rect.minY) / rect.height : 0
        return CGPoint(x: min(max(x, 0), 1), y: min(max(1 - y, 0), 1))
    }
}
