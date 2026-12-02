import SwiftUI

/// Card list home (Feature 1 / T01): empty state, list, scan entry, search
/// entry, and row navigation into card detail (T13).
struct CardListView: View {
    @StateObject var model: CardHolderViewModel
    let scanFlow: ScanFlowDependencies
    @State private var isScanPresented = false
    @State private var selectedCard: BusinessCard?

    init(model: CardHolderViewModel, scanFlow: ScanFlowDependencies) {
        _model = StateObject(wrappedValue: model)
        self.scanFlow = scanFlow
    }

    var body: some View {
        NavigationStack {
            Group {
                if model.isLoading && model.cards.isEmpty {
                    ProgressView("加载中…")
                } else if model.isEmpty {
                    emptyState
                } else {
                    cardList
                }
            }
            .navigationTitle("名片夹")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isScanPresented = true
                    } label: {
                        Label("扫描名片", systemImage: "plus.viewfinder")
                    }
                    .accessibilityIdentifier("scanEntry")
                }
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink {
                        CardSearchView(model: model)
                    } label: {
                        Label("搜索", systemImage: "magnifyingglass")
                    }
                    .accessibilityIdentifier("searchEntry")
                }
            }
            .navigationDestination(isPresented: $isScanPresented) {
                ScanEntryView(scanFlow: scanFlow) {
                    isScanPresented = false
                    Task { await model.loadCards() }
                }
            }
            .navigationDestination(item: $selectedCard) { card in
                CardDetailView(
                    card: card,
                    repository: scanFlow.repository,
                    onDeleted: {
                        selectedCard = nil
                        Task { await model.loadCards() }
                    },
                    onChanged: {
                        Task { await model.loadCards() }
                    }
                )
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
            Button {
                isScanPresented = true
            } label: {
                Text("扫描名片")
                    .fontWeight(.semibold)
                    .accessibilityIdentifier("emptyStateScanButton")
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("emptyStateScanButton")
        }
    }

    private var cardList: some View {
        List(model.filteredCards) { card in
            Button {
                selectedCard = card
            } label: {
                CardListRow(card: card)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("cardRow_\(card.displayName)")
        }
    }
}

private struct CardListRow: View {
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
