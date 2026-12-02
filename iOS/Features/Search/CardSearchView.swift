import SwiftUI

/// Real search page (Feature 8 / T15/T16): query-driven result list plus tag
/// chips. It shares the holder view model so search text, tag filter and the
/// loaded cards stay in sync with the card list.
struct CardSearchView: View {
    @ObservedObject var model: CardHolderViewModel

    var body: some View {
        VStack(spacing: 0) {
            searchBar
            tagFilter
            results
        }
        .navigationTitle("搜索")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("搜索姓名、公司、职位、部门、手机、电话、邮箱", text: $model.searchText)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("searchField")
            if !model.searchText.isEmpty {
                Button {
                    model.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .accessibilityIdentifier("clearSearchButton")
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private var tagFilter: some View {
        VStack(alignment: .leading, spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(model.allTags, id: \.self) { tag in
                        Button {
                            model.toggleTag(tag)
                        } label: {
                            Text(tag)
                                .font(.caption)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .foregroundStyle(model.selectedTag == tag ? Color.white : Color.primary)
                                .background(
                                    model.selectedTag == tag
                                        ? Color.accentColor
                                        : Color.secondary.opacity(0.12),
                                    in: Capsule()
                                )
                        }
                        .accessibilityIdentifier("tagChip_\(tag)")
                    }
                }
                .padding(.horizontal)
            }
            if let tag = model.selectedTag {
                HStack(spacing: 8) {
                    Text("标签：\(tag)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("activeTagLabel")
                    Button("清除") {
                        model.toggleTag(tag)
                    }
                    .font(.caption)
                    .accessibilityIdentifier("clearTagButton")
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var results: some View {
        if model.filteredCards.isEmpty {
            VStack {
                Spacer()
                Text("没有匹配的名片")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("searchEmpty")
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List(model.filteredCards) { card in
                HStack(spacing: 12) {
                    Circle()
                        .fill(Color.accentColor.opacity(0.14))
                        .frame(width: 40, height: 40)
                        .overlay(
                            Text(String(card.displayName.prefix(1)))
                                .font(.subheadline)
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
                    }
                    Spacer()
                }
                .accessibilityIdentifier("searchResult_\(card.displayName)")
            }
            .listStyle(.plain)
        }
    }
}
