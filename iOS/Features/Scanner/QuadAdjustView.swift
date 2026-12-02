import SwiftUI

/// Manual quad adjustment: drag the four corners, reset, cancel or confirm.
/// All coordinate math goes through `QuadGeometry`.
struct QuadAdjustView: View {
    let image: SendableCGImage
    let onConfirm: (NormalizedQuad) -> Void
    let onCancel: () -> Void

    @State private var quad: NormalizedQuad

    init(
        image: SendableCGImage,
        initialQuad: NormalizedQuad?,
        onConfirm: @escaping (NormalizedQuad) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.image = image
        self.onConfirm = onConfirm
        self.onCancel = onCancel
        _quad = State(initialValue: initialQuad ?? .defaultCentered)
    }

    var body: some View {
        GeometryReader { geo in
            let rect = fittedRect(in: geo.size)
            ZStack {
                Color.black.ignoresSafeArea()
                Image(decorative: image.image, scale: 1)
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
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("名片区域")
                .accessibilityIdentifier("quadOverlay")

                handle("quadHandleTopLeft", corner: .topLeft, rect: rect)
                handle("quadHandleTopRight", corner: .topRight, rect: rect)
                handle("quadHandleBottomLeft", corner: .bottomLeft, rect: rect)
                handle("quadHandleBottomRight", corner: .bottomRight, rect: rect)
            }
            .frame(width: geo.size.width, height: geo.size.height)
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
                Button("重置") {
                    quad = .defaultCentered
                }
                .accessibilityIdentifier("resetQuadButton")
                .frame(maxWidth: .infinity)
                Button("取消", role: .cancel) {
                    onCancel()
                }
                .accessibilityIdentifier("cancelQuadButton")
                .frame(maxWidth: .infinity)
                Button("确认") {
                    onConfirm(quad)
                }
                .accessibilityIdentifier("confirmQuadButton")
                .buttonStyle(.borderedProminent)
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
            .background(.bar)
        }
        .navigationTitle("调整名片区域")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func handle(_ identifier: String, corner: QuadCorner, rect: CGRect) -> some View {
        Circle()
            .fill(.white)
            .frame(width: 20, height: 20)
            .overlay(Circle().stroke(Color.accentColor, lineWidth: 2))
            .shadow(radius: 2)
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
            .position(viewPoint(point(for: corner), in: rect))
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named("quad"))
                    .onChanged { value in
                        let normalized = QuadGeometry.normalizedPoint(from: value.location, in: rect)
                        quad = quad.moved(corner: corner, to: normalized)
                    }
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(identifier)
            .accessibilityIdentifier(identifier)
    }

    private func point(for corner: QuadCorner) -> CGPoint {
        switch corner {
        case .topLeft: return quad.topLeft
        case .topRight: return quad.topRight
        case .bottomLeft: return quad.bottomLeft
        case .bottomRight: return quad.bottomRight
        }
    }

    private func fittedRect(in size: CGSize) -> CGRect {
        let imageSize = CGSize(width: image.image.width, height: image.image.height)
        guard imageSize.width > 0, imageSize.height > 0,
              size.width > 0, size.height > 0 else {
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

    private func viewPoint(_ normalized: CGPoint, in rect: CGRect) -> CGPoint {
        CGPoint(
            x: rect.minX + normalized.x * rect.width,
            y: rect.minY + (1 - normalized.y) * rect.height
        )
    }
}

extension NormalizedQuad {
    func moved(corner: QuadCorner, to point: CGPoint) -> NormalizedQuad {
        let result = QuadGeometry.moved(
            corner,
            to: point,
            in: (topLeft: topLeft, topRight: topRight, bottomLeft: bottomLeft, bottomRight: bottomRight)
        )
        return NormalizedQuad(
            topLeft: result.topLeft,
            topRight: result.topRight,
            bottomLeft: result.bottomLeft,
            bottomRight: result.bottomRight
        )
    }
}
