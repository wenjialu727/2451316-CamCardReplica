import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Card detail: fields, edit, tags, notes and delete (Feature 7).
struct CardDetailView: View {
    @StateObject private var model: CardDetailViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showDeleteConfirmation = false
    @State private var showErrorAlert = false
    @State private var showExporter = false
    @State private var exportDocument: VCardDocument?
    @State private var newTag = ""

    init(card: BusinessCard) {
        _model = StateObject(wrappedValue: CardDetailViewModel(card: card, repository: AppDependencies.repository))
    }

    var body: some View {
        Group {
            if model.isEditing {
                editForm
            } else {
                readOnlyContent
            }
        }
        .navigationTitle("名片详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                if model.isEditing {
                    Button("保存") {
                        Task { await save() }
                    }
                    .accessibilityIdentifier("saveCard")
                } else {
                    Button("编辑") {
                        model.beginEditing()
                    }
                    .accessibilityIdentifier("editCard")
                }
            }
            if !model.isEditing {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        exportCard()
                    } label: {
                        Label("导出", systemImage: "square.and.arrow.up")
                    }
                    .accessibilityIdentifier("exportCard")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) {
                        showDeleteConfirmation = true
                    } label: {
                        Label("删除", systemImage: "trash")
                    }
                    .accessibilityIdentifier("deleteCard")
                }
            }
        }
        .confirmationDialog("删除这张名片？", isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
            Button("删除", role: .destructive) {
                Task { await deleteAndDismiss() }
            }
            Button("取消", role: .cancel) {}
        }
        .alert("操作失败", isPresented: $showErrorAlert) {
            Button("好") {
                model.dismissError()
            }
        } message: {
            Text(model.errorMessage ?? "")
        }
        .onChange(of: model.errorMessage) { _, newValue in
            showErrorAlert = newValue != nil
        }
        .fileExporter(
            isPresented: $showExporter,
            document: exportDocument,
            contentType: .vCard,
            defaultFilename: "\(model.displayName).vcf"
        ) { _ in
            // The system save UI handles success/cancel; no extra state needed.
        }
    }

    // MARK: - Read-only content

    private var readOnlyContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                imagePlaceholder
                fieldsSection
                if !model.sortedTags.isEmpty {
                    tagsSection
                }
                addTagSection
                notesSection
            }
            .padding()
        }
    }

    private var imagePlaceholder: some View {
        Group {
            if let name = model.card.originalImageFileName,
               let uiImage = UIImage(contentsOfFile: AppDependencies.imageStore.url(for: name).path) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 150)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.secondarySystemBackground))
                    .frame(height: 150)
                    .overlay {
                        VStack(spacing: 8) {
                            Image(systemName: "photo")
                                .font(.largeTitle)
                                .foregroundStyle(.secondary)
                            Text(model.card.originalImageFileName == nil ? "暂无原图" : "原图文件缺失")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
            }
        }
        .accessibilityIdentifier("originalImagePlaceholder")
    }

    private var fieldsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("联系方式")
                .font(.headline)
            FieldRow(label: "姓名", value: model.card.name, identifier: "detailName")
            FieldRow(label: "公司", value: model.card.company, identifier: "detailCompany")
            FieldRow(label: "职位", value: model.card.jobTitle, identifier: "detailJobTitle")
            FieldRow(label: "部门", value: model.card.department, identifier: "detailDepartment")
            FieldRow(label: "手机", value: model.card.mobile, identifier: "detailMobile", action: callAction(for: model.card.mobile))
            FieldRow(label: "手机2", value: model.card.mobile2, identifier: "detailMobile2", action: callAction(for: model.card.mobile2))
            FieldRow(label: "电话", value: model.card.phone, identifier: "detailPhone", action: callAction(for: model.card.phone))
            FieldRow(label: "电话2", value: model.card.phone2, identifier: "detailPhone2", action: callAction(for: model.card.phone2))
            FieldRow(label: "传真", value: model.card.fax, identifier: "detailFax", action: callAction(for: model.card.fax))
            FieldRow(label: "邮箱", value: model.card.email, identifier: "detailEmail", action: mailAction(for: model.card.email))
            FieldRow(label: "邮箱2", value: model.card.email2, identifier: "detailEmail2", action: mailAction(for: model.card.email2))
            FieldRow(label: "网址", value: model.card.website, identifier: "detailWebsite", action: webAction(for: model.card.website))
            FieldRow(label: "地址", value: model.card.address, identifier: "detailAddress")
        }
    }

    private var tagsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("标签")
                .font(.headline)
            FlowLayout(spacing: 8) {
                ForEach(model.sortedTags, id: \.self) { tag in
                    TagChip(title: tag) {
                        Task { await model.removeTag(tag) }
                    }
                }
            }
        }
    }

    private var addTagSection: some View {
        HStack(spacing: 8) {
            TextField("添加标签", text: $newTag)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("newTagField")
            Button("添加") {
                let tag = newTag
                newTag = ""
                Task { await model.addTag(tag) }
            }
            .disabled(newTag.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityIdentifier("addTagButton")
        }
    }

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("备注")
                .font(.headline)
            Text(model.card.notes.isEmpty ? "无备注" : model.card.notes)
                .font(.subheadline)
                .foregroundStyle(model.card.notes.isEmpty ? .tertiary : .primary)
                .accessibilityIdentifier("detailNotes")
        }
    }

    // MARK: - Edit form

    private var editForm: some View {
        Form {
            Section("基本信息") {
                editField("姓名", text: $model.draftName, identifier: "editName")
                editField("公司", text: $model.draftCompany, identifier: "editCompany")
                editField("职位", text: $model.draftJobTitle, identifier: "editJobTitle")
                editField("部门", text: $model.draftDepartment, identifier: "editDepartment")
            }
            Section("联系方式") {
                editField("手机", text: $model.draftMobile, identifier: "editMobile")
                editField("手机2", text: $model.draftMobile2, identifier: "editMobile2")
                editField("电话", text: $model.draftPhone, identifier: "editPhone")
                editField("电话2", text: $model.draftPhone2, identifier: "editPhone2")
                editField("传真", text: $model.draftFax, identifier: "editFax")
                editField("邮箱", text: $model.draftEmail, identifier: "editEmail")
                editField("邮箱2", text: $model.draftEmail2, identifier: "editEmail2")
                editField("网址", text: $model.draftWebsite, identifier: "editWebsite")
                editField("地址", text: $model.draftAddress, identifier: "editAddress")
            }
            Section("备注") {
                editField("备注", text: $model.draftNotes, identifier: "editNotes")
            }
            Section {
                Button("取消编辑", role: .cancel) {
                    model.cancelEditing()
                }
            }
        }
    }

    private func editField(_ label: String, text: Binding<String>, identifier: String) -> some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(width: 64, alignment: .leading)
            TextField(label, text: text)
                .accessibilityIdentifier(identifier)
        }
    }

    // MARK: - Actions

    private func save() async {
        if await model.saveDraft() {
            // stay on the read-only view
        }
    }

    private func deleteAndDismiss() async {
        if await model.deleteCard() {
            dismiss()
        }
    }

    private func exportCard() {
        exportDocument = VCardDocument(text: VCardBuilder.vCard(model.card))
        showExporter = true
    }

    private func callAction(for value: String) -> URL? {
        let digits = value.filter { $0.isNumber }
        guard !digits.isEmpty else { return nil }
        return URL(string: "tel:\(digits)")
    }

    private func mailAction(for value: String) -> URL? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, CardFieldValidation.isValidEmail(trimmed) else { return nil }
        return URL(string: "mailto:\(trimmed)")
    }

    private func webAction(for value: String) -> URL? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, CardFieldValidation.isValidWebsite(trimmed) else { return nil }
        let candidate = trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") ? trimmed : "https://\(trimmed)"
        return URL(string: candidate)
    }
}

private struct FieldRow: View {
    let label: String
    let value: String
    let identifier: String
    var action: URL? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(width: 48, alignment: .leading)
            if let action, !value.isEmpty {
                Link(destination: action) {
                    Text(value)
                        .font(.subheadline)
                        .foregroundStyle(.blue)
                        .multilineTextAlignment(.leading)
                }
                .accessibilityIdentifier(identifier)
            } else {
                Text(value.isEmpty ? "—" : value)
                    .font(.subheadline)
                    .foregroundStyle(value.isEmpty ? .tertiary : .primary)
                    .multilineTextAlignment(.leading)
                    .accessibilityIdentifier(identifier)
            }
        }
    }
}

private struct TagChip: View {
    let title: String
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Text(title)
                .font(.caption)
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
                    .font(.caption2)
            }
            .accessibilityLabel("移除标签\(title)")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color.accentColor.opacity(0.12)))
        .accessibilityIdentifier("tag_\(title)")
    }
}

/// Minimal wrapping layout for tag chips.
private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: width == .infinity ? x : width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

private struct VCardDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.vCard]
    let text: String

    init(text: String) {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        if let data = configuration.file.regularFileContents {
            text = String(decoding: data, as: UTF8.self)
        } else {
            text = ""
        }
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}
