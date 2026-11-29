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
    @State private var showAdjustRegion = false
    @State private var isAdjusting = false
    @State private var adjustErrorMessage: String?
    @State private var imageSaveWarning: String?

    /// Called after a successful save so the scan entry layer can also pop.
    let onSaved: () -> Void

    /// `result == nil` opens the same form as a blank manual-entry page
    /// (no image, no OCR section); saving then pops back by itself.
    init(result: CardScanPipelineResult?, extraction: FieldExtractionResult, onSaved: @escaping () -> Void) {
        _model = StateObject(wrappedValue: ScanConfirmViewModel(
            extraction: extraction,
            ocr: result?.ocr ?? OcrResult(lines: []),
            repository: AppDependencies.repository
        ))
        _result = State(initialValue: result)
        self.onSaved = onSaved
    }

    @State private var result: CardScanPipelineResult?

    var body: some View {
        Form {
            if let result {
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

                    if isAdjusting {
                        ProgressView("重新识别中…")
                            .accessibilityIdentifier("adjustingIndicator")
                    }

                    // Peer review A4: the automatically detected quad is only a
                    // starting point; both detected and missed cases can adjust.
                    Button {
                        showAdjustRegion = true
                    } label: {
                        Label(result.cardRect == nil ? "手动框选名片区域" : "调整识别区域", systemImage: "rectangle.dashed")
                    }
                    .font(.subheadline)
                    .accessibilityIdentifier("adjustRegion")

                    if result.cardRect != nil {
                        Button {
                            Task { await rotateCorrected() }
                        } label: {
                            Label("旋转矫正 90°", systemImage: "rotate.right")
                        }
                        .font(.subheadline)
                        .accessibilityIdentifier("rotateButton")
                    }

                    if result.appliedQuarterTurns != 0 {
                        Label("已自动旋转 \(result.appliedQuarterTurns * 90)°", systemImage: "arrow.triangle.2.circlepath")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("autoRotatedBadge")
                    }

                    Button {
                        showRawOCR = true
                    } label: {
                        Label("查看原始 OCR 输出（中间态）", systemImage: "doc.text.magnifyingglass")
                    }
                    .accessibilityIdentifier("showRawOCR")
                }
            }

            Section("基本信息") {
                confirmField("姓名", key: .name, text: $model.draftName)
                confirmField("公司", key: .company, text: $model.draftCompany)
                confirmField("职位", key: .jobTitle, text: $model.draftJobTitle)
                confirmField("部门", key: .department, text: $model.draftDepartment)
            }

            Section("联系方式") {
                confirmField("手机", key: .mobile, text: $model.draftMobile)
                confirmField("手机2", key: .mobile2, text: $model.draftMobile2)
                confirmField("电话", key: .phone, text: $model.draftPhone)
                confirmField("电话2", key: .phone2, text: $model.draftPhone2)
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
                .disabled(!model.canSave || model.isSaving || isAdjusting)
                .accessibilityIdentifier("confirmSave")
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
            .background(.bar)
        }
        .navigationTitle("确认名片信息")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $showRawOCR) {
            if let result {
                ScanResultView(result: result)
            }
        }
        .fullScreenCover(isPresented: $showAdjustRegion) {
            if let result {
                NavigationStack {
                    QuadAdjustView(image: result.original, initialQuad: result.cardRect) { quad in
                        showAdjustRegion = false
                        rerunPipeline(with: quad)
                    }
                }
            }
        }
        .alert("无法保存", isPresented: $showErrorAlert) {
            Button("好") {
                model.dismissError()
            }
        } message: {
            Text(model.errorMessage ?? "")
        }
        .alert("重新识别失败", isPresented: .init(
            get: { adjustErrorMessage != nil },
            set: { if !$0 { adjustErrorMessage = nil } }
        )) {
            Button("好") { adjustErrorMessage = nil }
        } message: {
            Text(adjustErrorMessage ?? "")
        }
        .alert("名片已保存", isPresented: .init(
            get: { imageSaveWarning != nil },
            set: { if !$0 { imageSaveWarning = nil } }
        )) {
            Button("好") { onSaved() }
        } message: {
            Text(imageSaveWarning ?? "")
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
        guard let result else {
            // Manual entry: nothing to persist except the draft itself.
            if await model.save() {
                dismiss()
            }
            return
        }
        // Peer review A3: the JSON write must succeed for the card to be
        // reported as saved; a failed image write only drops that reference
        // and surfaces a warning, so no dangling image path is ever stored.
        let outcome = await model.saveScan(
            originalImage: result.original,
            correctedImage: result.cardRect != nil ? result.corrected : nil,
            imageStore: AppDependencies.imageStore
        )
        guard outcome.saved else { return }
        if let warning = outcome.imageWarning {
            imageSaveWarning = warning
        } else {
            onSaved()
        }
    }

    /// 用用户调整的四角重跑「矫正 → 方向纠正 → OCR → 提取」，刷新本页字段与缩略图。
    private func rerunPipeline(with quad: NormalizedQuad) {
        guard let result else { return }
        isAdjusting = true
        let original = result.original
        Task { @MainActor in
            do {
                let updated = try await CardVisionService().processCroppedAsync(cgImage: original, quad: quad)
                let extraction = CardFieldExtractor().extract(from: updated.ocr)
                self.result = updated
                model.reload(extraction: extraction, ocr: updated.ocr)
            } catch {
                adjustErrorMessage = "重新识别失败：\(error.localizedDescription)"
            }
            isAdjusting = false
        }
    }

    /// 手动方向矫正：旋转矫正图后重新 OCR 与提取（Feature 3）。OCR 在后台执行，
    /// 避免主线程被 Vision 阻塞（peer review R02）。
    private func rotateCorrected() async {
        guard let result else { return }
        let service = CardVisionService()
        guard let rotated = try? service.rotate(result.corrected, quarterTurns: 1) else {
            adjustErrorMessage = "旋转失败：无法生成旋转后的图片"
            return
        }
        guard let ocr = try? await service.recognizeTextAsync(in: rotated) else { return }
        let extraction = CardFieldExtractor().extract(from: ocr)
        self.result = CardScanPipelineResult(
            original: result.original,
            corrected: rotated,
            ocr: ocr,
            cardRect: result.cardRect,
            appliedQuarterTurns: (result.appliedQuarterTurns + 1) % 4
        )
        model.reload(extraction: extraction, ocr: ocr)
    }
}
