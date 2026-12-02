import SwiftUI

/// Card detail (Feature 7 / T13): read-only field summary, tag management,
/// inline editing (T14) and deletion (T17). All mutations go through the same
/// repository instance the list uses, so returning to the holder always shows
/// the latest state.
struct CardDetailView: View {
    @StateObject private var model: CardDetailViewModel
    private let onDeleted: () -> Void
    private let onChanged: () -> Void

    @State private var tagInput = ""
    @State private var isSaving = false
    @State private var isDeleteAlertPresented = false

    init(
        card: BusinessCard,
        repository: any CardRepository,
        onDeleted: @escaping () -> Void,
        onChanged: @escaping () -> Void
    ) {
        _model = StateObject(wrappedValue: CardDetailViewModel(card: card, repository: repository))
        self.onDeleted = onDeleted
        self.onChanged = onChanged
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if model.isEditing {
                    editContent
                } else {
                    readOnlyContent
                }
                if let error = model.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .accessibilityIdentifier("detailError")
                }
            }
            .padding()
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if model.isEditing {
                editActionBar
            }
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(model.displayName)
                    .font(.headline)
                    .accessibilityIdentifier("detailTitle")
            }
            if !model.isEditing {
                ToolbarItem(placement: .primaryAction) {
                    Button("编辑") {
                        model.beginEditing()
                    }
                    .accessibilityIdentifier("detailEditButton")
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("删除名片", role: .destructive) {
                        isDeleteAlertPresented = true
                    }
                    .accessibilityIdentifier("detailDeleteButton")
                }
            }
        }
        .alert("删除名片", isPresented: $isDeleteAlertPresented) {
            Button("删除", role: .destructive) {
                Task { await delete() }
            }
            .accessibilityIdentifier("deleteConfirmButton")
            Button("取消", role: .cancel) {}
        } message: {
            Text("删除后不可恢复。")
        }
    }

    // MARK: - Read-only

    private var readOnlyContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(FieldKey.allCases.filter { $0 != .notes }, id: \.self) { key in
                    fieldRow(for: key)
                }
            }
            notesBlock
            tagsBlock
        }
    }

    private func fieldRow(for key: FieldKey) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(key.displayName)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(width: 72, alignment: .leading)
            Text(displayValue(model.card[key]))
                .font(.body)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("detailField_\(key.rawValue)")
        }
    }

    private var notesBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("备注")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("detailNotes")
            Text(displayValue(model.card.notes))
                .font(.body)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("detailField_notes")
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }

    private var tagsBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("标签")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if model.sortedTags.isEmpty {
                Text("暂无标签")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            } else {
                ForEach(model.sortedTags, id: \.self) { tag in
                    HStack(spacing: 8) {
                        Text(tag)
                            .font(.callout)
                            .accessibilityIdentifier("detailTag_\(tag)")
                        Spacer()
                        Button {
                            Task { await model.removeTag(tag) }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityIdentifier("removeTagButton_\(tag)")
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.accentColor.opacity(0.1), in: Capsule())
                }
            }
            HStack(spacing: 8) {
                TextField("新增标签", text: $tagInput)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("tagInput")
                Button("添加") {
                    addTag()
                }
                .accessibilityIdentifier("addTagButton")
                .disabled(trimmedTagInput.isEmpty)
            }
        }
    }

    // MARK: - Edit

    private var editContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(FieldKey.allCases, id: \.self) { key in
                VStack(alignment: .leading, spacing: 4) {
                    Text(key.displayName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    TextField(key.displayName, text: binding(for: key), axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityIdentifier("editField_\(key.rawValue)")
                }
            }
        }
    }

    private var editActionBar: some View {
        HStack(spacing: 12) {
            Button("取消") {
                model.cancelEditing()
            }
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier("editCancelButton")

            Button {
                Task { await save() }
            } label: {
                if isSaving {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else {
                    Text("保存修改")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(!model.canSaveDraft || isSaving)
            .accessibilityIdentifier("editSaveButton")
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.bar)
    }

    // MARK: - Actions

    private func addTag() {
        let tag = trimmedTagInput
        guard !tag.isEmpty else { return }
        Task {
            if await model.addTag(tag) {
                tagInput = ""
            }
        }
    }

    private func save() async {
        isSaving = true
        let saved = await model.saveDraft()
        isSaving = false
        if saved {
            onChanged()
        }
    }

    private func delete() async {
        let deleted = await model.deleteCard()
        if deleted {
            onDeleted()
        }
    }

    // MARK: - Helpers

    private var trimmedTagInput: String {
        tagInput.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func displayValue(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "—" : trimmed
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
