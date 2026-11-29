import SwiftUI

/// Card holder home: list, empty state, search and scan entry (Feature 1).
struct CardHolderView: View {
    @StateObject var model: CardHolderViewModel

    init(model: CardHolderViewModel) {
        _model = StateObject(wrappedValue: model)
    }

    var body: some View {
        NavigationStack {
            Group {
                if model.isLoading && model.cards.isEmpty {
                    ProgressView("加载中…")
                } else if model.isEmpty {
                    emptyState
                } else if model.filteredCards.isEmpty {
                    ContentUnavailableView.search
                } else {
                    cardList
                }
            }
            .navigationTitle("名片夹")
            .searchable(text: $model.searchText, prompt: "搜索姓名、公司、职位、部门、电话、邮箱")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink {
                        ScanEntryView()
                    } label: {
                        Label("扫描名片", systemImage: "plus.viewfinder")
                    }
                    .accessibilityIdentifier("scanEntry")
                }
                ToolbarItem(placement: .primaryAction) {
                    // Peer review A5: CamCard's "+" also offers manual entry.
                    // Reuses the confirmation form in blank (no-image) mode.
                    NavigationLink {
                        ScanConfirmView(
                            result: nil,
                            extraction: FieldExtractionResult(
                                fields: [],
                                card: BusinessCard(),
                                unmatchedLines: [],
                                warnings: []
                            )
                        ) {}
                    } label: {
                        Label("手动输入", systemImage: "square.and.pencil")
                    }
                    .accessibilityIdentifier("manualEntry")
                }
            }
            .onAppear {
                Task { await model.loadCards() }
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("名片夹为空", systemImage: "tray")
        } description: {
            Text("扫描或导入第一张名片，开始建立联系人")
        } actions: {
            NavigationLink {
                ScanEntryView()
            } label: {
                Text("扫描名片")
                    .fontWeight(.semibold)
            }
            .buttonStyle(.borderedProminent)
        }
        .accessibilityIdentifier("holderEmptyState")
    }

    private var cardList: some View {
        VStack(spacing: 0) {
            if !model.allTags.isEmpty {
                tagFilterBar
            }
            List(model.filteredCards) { card in
                NavigationLink(value: card) {
                    CardRow(card: card)
                }
                .accessibilityIdentifier("cardRow_\(card.displayName)")
            }
            .navigationDestination(for: BusinessCard.self) { card in
                CardDetailView(card: card)
            }
        }
    }

    private var tagFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(model.allTags, id: \.self) { tag in
                    Button {
                        model.toggleTag(tag)
                    } label: {
                        Text(tag)
                            .font(.subheadline)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                model.selectedTag == tag
                                    ? Color.accentColor
                                    : Color(.secondarySystemBackground)
                            )
                            .foregroundStyle(model.selectedTag == tag ? .white : .primary)
                            .clipShape(Capsule())
                    }
                    .accessibilityIdentifier("tagFilter_\(tag)")
                    .contextMenu {
                        Button(role: .destructive) {
                            Task { await model.deleteTag(tag) }
                        } label: {
                            Label("删除此标签", systemImage: "trash")
                        }
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
    }
}

private struct CardRow: View {
    let card: BusinessCard

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color.accentColor.opacity(0.14))
                .frame(width: 44, height: 44)
                .overlay(
                    Text(String(card.displayName.prefix(1)))
                        .font(.headline)
                        .foregroundStyle(Color.accentColor)
                )
            VStack(alignment: .leading, spacing: 3) {
                Text(card.displayName)
                    .font(.headline)
                    .lineLimit(1)
                if !card.summaryLine.isEmpty {
                    Text(card.summaryLine)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                if !card.email.isEmpty {
                    Text(card.email)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }
            Spacer()
        }
        .padding(.vertical, 2)
    }
}
