import SwiftUI

/// VCF export preview (Feature 10 / T19): every card sorted by display name,
/// encoded into a single VCF 3.0 document with a share action. No Contacts
/// write is attempted.
struct ExportSheet: View {
    @Environment(\.dismiss) private var dismiss

    private let cards: [BusinessCard]
    private let vcfText: String

    init(cards: [BusinessCard]) {
        let ordered = cards.sorted { $0.displayName < $1.displayName }
        self.cards = ordered
        self.vcfText = VCardBuilder.vCard(ordered)
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("共 \(cards.count) 张")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("exportCount")
                ScrollView {
                    Text(vcfText)
                        .font(.system(.caption, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                        .accessibilityIdentifier("exportText")
                }
            }
            .padding()
            .navigationTitle("导出名片")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                HStack(spacing: 12) {
                    ShareLink(item: vcfText) {
                        Label("分享", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .accessibilityIdentifier("exportShareButton")

                    Button("关闭") {
                        dismiss()
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("exportCloseButton")
                }
                .padding(.horizontal)
                .padding(.vertical, 10)
                .background(.bar)
            }
        }
    }
}
