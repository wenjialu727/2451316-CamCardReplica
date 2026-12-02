import SwiftUI

/// Placeholder for the scanner flow (T02). Real capture, detection and OCR
/// arrive in R2–R4; this view only proves the navigation route works.
struct ScannerPlaceholderView: View {
    var body: some View {
        ContentUnavailableView {
            Label("扫描名片", systemImage: "viewfinder")
        } description: {
            Text("扫描功能在 R2 接入")
        }
        .navigationTitle("扫描名片")
        .navigationBarTitleDisplayMode(.inline)
    }
}
