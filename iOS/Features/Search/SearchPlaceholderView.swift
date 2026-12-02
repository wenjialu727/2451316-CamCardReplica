import SwiftUI

/// Placeholder for the search route. Query logic is implemented in R7.
struct SearchPlaceholderView: View {
    var body: some View {
        ContentUnavailableView {
            Label("搜索名片", systemImage: "magnifyingglass")
        } description: {
            Text("搜索功能在 R7 接入")
        }
        .navigationTitle("搜索")
        .navigationBarTitleDisplayMode(.inline)
    }
}
