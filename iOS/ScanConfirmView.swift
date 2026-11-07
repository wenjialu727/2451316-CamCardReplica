import SwiftUI

/// W4 confirmation page (Feature 6, T11): the user reviews and corrects the
/// extracted fields before anything is persisted. Shows the captured card, the
/// raw OCR intermediate state (T07) and per-field provenance (source line +
/// confidence), highlighting fields flagged for review. Save persists only the
/// confirmed draft; cancel discards it.
struct ScanConfirmView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var model: ScanConfirmViewModel
    @State private var showErrorAlert = false
    @State private var showRawOCR = false

    /// Called after a successful save so the scan entry layer can also pop.
    let onSaved: () -> Void

    init(result: CardScanPipelineResult, extraction: FieldExtractionResult, onSaved: @escaping () -> Void) {
        _model = StateObject(wrappedValue: ScanConfirmViewModel(
            extraction: extraction,
            ocr: result.ocr,
            repository: AppDependencies.repository
        ))
        _result = State(initialValue: result)
        self.onSaved = onSaved
    }

    @State private var result: CardScanPipelineResult

    var body: some View {
        Form {
            Section("识别结果") {
                HStack(spacing: 12) {
                    imageThumbnail(result.original, label: "原图", quad: result.cardRect)
                    if result.cardRect != nil {
                        imageThumbnail(result.corrected, label: "矫正后", quad: nil)
                    } else {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color(.secondarySystemBackground))
                            .frame(maxWidth: .infinity)
                            .frame(height: 90)
                            .overlay(Text("未检测到名片区域").font(.caption).foregroundStyle(.tertiary))
                    }
                }

                if !model.reviewFields.isEmpty {
                    Label("\(model.reviewFields.count) 个字段待复核", systemImage: "exclamationmark.triangle")
                        .font(.subheadline)
                        .foregroundStyle(.orange)
                        .accessibilityIdentifier("reviewBanner")
                }

                if result.cardRect != nil {
                    Button {
                        rotateCorrected()
                    } label: {
                        Label("旋转矫正 90°", systemImage: "rotate.right")
                    }
                    .font(.subheadline)
                    .accessibilityIdentifier("rotateButton")
                }

                Button {
                    showRawOCR = true
                } label: {
                    Label("查看原始 OCR 输出（中间态）", systemImage: "doc.text.magnifyingglass")
                }
                .accessibilityIdentifier("showRawOCR")
            }

            Section("基本信息") {
                confirmField("姓名", key: .name, text: $model.draftName)
                confirmField("公司", key: .company, text: $model.draftCompany)
                confirmField("职位", key: .jobTitle, text: $model.draftJobTitle)
                confirmField("部门", key: .department, text: $model.draftDepartment)
            }

            Section("联系方式") {
                confirmField("手机", key: .mobile, text: $model.draftMobile)
                confirmField("电话", key: .phone, text: $model.draftPhone)
                confirmField("传真", key: .fax, text: $model.draftFax)
                confirmField("邮箱", key: .email, text: $model.draftEmail)
                confirmField("邮箱2", key: .email2, text: $model.draftEmail2)
                confirmField("网址", key: .website, text: $model.draftWebsite)
                confirmField("地址", key: .address, text: $model.draftAddress)
            }

            Section("备注") {
                TextField("备注", text: $model.draftNotes, axis: .vertical)
                    .accessibilityIdentifier("confirmNotes")
            }

            if model.hasUnmatchedLines {
                Section("未能归类的内容") {
                    Text(model.unmatchedLines.joined(separator: "、"))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // Fixed bottom action bar: always rendered (unlike lazy Form rows),
            // reachable in UI tests, and matches mobile confirmation patterns.
            HStack(spacing: 12) {
                Button("取消", role: .cancel) {
                    dismiss()
                }
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("confirmCancel")

                Button("保存到名片夹") {
                    Task { await saveAndDismiss() }
                }
                .frame(maxWidth: .infinity)
                .buttonStyle(.borderedProminent)
                .disabled(!model.canSave || model.isSaving)
                .accessibilityIdentifier("confirmSave")
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
            .background(.bar)
        }
        .navigationTitle("确认名片信息")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $showRawOCR) {
            ScanResultView(result: result)
        }
        .alert("无法保存", isPresented: $showErrorAlert) {
            Button("好") {
                model.dismissError()
            }
        } message: {
            Text(model.errorMessage ?? "")
        }
        .onChange(of: model.errorMessage) { _, newValue in
            showErrorAlert = newValue != nil
        }
    }

    private func imageThumbnail(_ image: CGImage, label: String, quad: NormalizedQuad?) -> some View {
        VStack(spacing: 4) {
            CardImageWithBoundary(image: image, quad: quad, height: 90)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private func confirmField(_ label: String, key: FieldKey, text: Binding<String>) -> some View {
        let needsReview = model.reviewFields.contains { $0.key == key }
        let source = model.reviewFields.first { $0.key == key }
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                if needsReview {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
                Text(label)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(width: 64, alignment: .leading)
                TextField(label, text: text)
                    .accessibilityIdentifier("confirm_\(key.rawValue)")
            }
            if let source {
                Text("识别自「\(source.sourceLine)」· 置信度 \(String(format: "%.2f", source.confidence))")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func saveAndDismiss() async {
        guard model.canSave else {
            _ = await model.save() // 触发 errorMessage，提示至少填写姓名或公司
            return
        }
        // W5: persist the original (and corrected, when detection succeeded)
        // images before saving, then reference the file names on the card.
        let originalName = "\(UUID().uuidString).png"
        try? AppDependencies.imageStore.save(result.original, name: originalName)
        var processedName: String?
        if result.cardRect != nil {
            processedName = "\(UUID().uuidString).png"
            try? AppDependencies.imageStore.save(result.corrected, name: processedName!)
        }

        if await model.save(originalImageFileName: originalName, processedImageFileName: processedName) {
            // Let the entry page own the unwinding so both pushed pages
            // (confirm → scan entry) pop back to the holder.
            onSaved()
        }
    }

    /// 手动方向矫正：旋转矫正图后重新 OCR 与提取（Feature 3）。
    @MainActor
    private func rotateCorrected() {
        let service = CardVisionService()
        let rotated = service.rotate(result.corrected, quarterTurns: 1)
        guard let ocr = try? service.recognizeText(in: rotated) else { return }
        let extraction = CardFieldExtractor().extract(from: ocr)
        result = CardScanPipelineResult(
            original: result.original,
            corrected: rotated,
            ocr: ocr,
            cardRect: result.cardRect
        )
        model.reload(extraction: extraction, ocr: ocr)
    }
}
