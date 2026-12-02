import SwiftUI

/// Confirmation page (Feature 6, T11/T12): the corrected card, the raw OCR
/// intermediate state, and every extracted field pre-filled for manual
/// correction. Nothing is written until 保存 is tapped; cancel pops back with no
/// side effects. Fields flagged for review are highlighted with provenance.
struct CardConfirmView: View {
    let originalImage: SendableCGImage
    let correctedImage: SendableCGImage
    let imageStore: CardImageStore
    let autoRotatedDegrees: Int
    let onSaved: () -> Void
    let onCancel: () -> Void

    @StateObject private var model: ScanConfirmViewModel
    @State private var imageWarningMessage: String?

    private let extractedFieldCount: Int

    init(
        originalImage: SendableCGImage,
        correctedImage: SendableCGImage,
        ocr: OcrResult,
        extraction: FieldExtractionResult,
        repository: any CardRepository,
        imageStore: CardImageStore,
        clock: any Clock,
        identifier: any Identifier,
        autoRotatedDegrees: Int,
        onSaved: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.originalImage = originalImage
        self.correctedImage = correctedImage
        self.imageStore = imageStore
        self.autoRotatedDegrees = autoRotatedDegrees
        self.onSaved = onSaved
        self.onCancel = onCancel
        self.extractedFieldCount = extraction.fields.count
        _model = StateObject(wrappedValue: ScanConfirmViewModel(
            extraction: extraction,
            ocr: ocr,
            repository: repository,
            clock: clock,
            identifier: identifier
        ))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if model.hasReview {
                    reviewBanner
                }
                Image(decorative: correctedImage.image, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .frame(maxWidth: .infinity)
                correctedNotice
                if autoRotatedDegrees % 360 != 0 {
                    Text("已自动旋转 \(autoRotatedDegrees)°")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("autoRotatedMarker")
                }
                Button("重拍 / 重新选择") {
                    onCancel()
                }
                .accessibilityIdentifier("retakeButton")
                ocrRawText
                fieldsSection
                if model.hasUnmatchedLines {
                    unmatchedSection
                }
                if let error = model.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .accessibilityIdentifier("confirmError")
                }
            }
            .padding()
        }
        .navigationTitle("确认名片")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            actionBar
        }
        .alert("图片保存失败", isPresented: imageWarningBinding) {
            Button("好") {
                imageWarningMessage = nil
                onSaved()
            }
        } message: {
            Text(imageWarningMessage ?? "")
        }
    }

    private var reviewBanner: some View {
        Label("\(model.reviewCount) 个字段待复核", systemImage: "exclamationmark.triangle")
            .font(.subheadline)
            .foregroundStyle(.orange)
            .accessibilityIdentifier("reviewBanner")
    }

    private var correctedNotice: some View {
        Text("矫正完成，已识别 \(model.ocr.lines.count) 行，提取 \(extractedFieldCount) 个字段")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier("correctedNotice")
    }

    private var ocrRawText: some View {
        Text(rawPreview)
            .font(.system(.caption, design: .monospaced))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            .accessibilityIdentifier("ocrRawText")
    }

    private var rawPreview: String {
        guard !model.ocr.isEmpty else { return "未识别到文字" }
        let lines = model.ocr.recognizedText.split(separator: "\n", omittingEmptySubsequences: false)
        guard lines.count > 8 else { return model.ocr.recognizedText }
        return lines.prefix(8).joined(separator: "\n") + "\n…"
    }

    private var fieldsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(FieldKey.allCases, id: \.self) { key in
                fieldRow(for: key)
            }
        }
    }

    private func fieldRow(for key: FieldKey) -> some View {
        let source = model.source(for: key)
        let needsReview = source?.needsReview ?? false
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text(key.displayName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(width: 64, alignment: .leading)
                TextField(key.displayName, text: binding(for: key))
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("confirmField_\(key.rawValue)")
                if needsReview {
                    Text("待复核")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }
            if let source {
                Text("来源：\(source.rawLine)・置信度 \(String(format: "%.2f", source.confidence))")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
        .padding(.leading, needsReview ? 8 : 0)
        .background(
            needsReview ? Color.orange.opacity(0.12) : Color.clear,
            in: RoundedRectangle(cornerRadius: 6)
        )
        .overlay(alignment: .leading) {
            if needsReview {
                Capsule()
                    .fill(Color.orange)
                    .frame(width: 3)
            }
        }
    }

    private var unmatchedSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("未能归类的内容")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            ForEach(Array(model.unmatchedLines.enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }

    private var actionBar: some View {
        VStack(spacing: 8) {
            if !model.canSave {
                Text("姓名与公司不能同时为空")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("emptyCardHint")
            }
            HStack(spacing: 12) {
                Button("取消") {
                    onCancel()
                }
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("confirmCancel")

                Button {
                    Task { await save() }
                } label: {
                    if model.isSaving {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("保存")
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!model.canSave || model.isSaving)
                .accessibilityIdentifier("confirmSave")
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.bar)
    }

    private var imageWarningBinding: Binding<Bool> {
        Binding(
            get: { imageWarningMessage != nil },
            set: { if !$0 { imageWarningMessage = nil } }
        )
    }

    private func save() async {
        let outcome = await model.saveScan(
            originalImage: originalImage.image,
            correctedImage: correctedImage.image,
            imageStore: imageStore
        )
        guard outcome.saved else { return }
        if let warning = outcome.imageWarning {
            imageWarningMessage = warning
        } else {
            onSaved()
        }
    }

    private func binding(for key: FieldKey) -> Binding<String> {
        switch key {
        case .name: return $model.draftName
        case .company: return $model.draftCompany
        case .jobTitle: return $model.draftJobTitle
        case .department: return $model.draftDepartment
        case .mobile: return $model.draftMobile
        case .mobile2: return $model.draftMobile2
        case .phone: return $model.draftPhone
        case .phone2: return $model.draftPhone2
        case .fax: return $model.draftFax
        case .email: return $model.draftEmail
        case .email2: return $model.draftEmail2
        case .website: return $model.draftWebsite
        case .address: return $model.draftAddress
        case .notes: return $model.draftNotes
        }
    }
}
