import SwiftUI

/// Manual card creation (card-holder "Manual card creation entry"): a blank
/// editable form that writes through the same `CardRepository` as the scan
/// flow. Saving closes the page and the holder reloads immediately.
struct ManualCardView: View {
    @StateObject private var model: CardDetailViewModel
    private let onSaved: () -> Void
    private let onCancel: () -> Void

    @State private var isSaving = false

    init(
        repository: any CardRepository,
        onSaved: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) {
        _model = StateObject(wrappedValue: CardDetailViewModel(card: BusinessCard(), repository: repository))
        self.onSaved = onSaved
        self.onCancel = onCancel
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(FieldKey.allCases, id: \.self) { key in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(key.displayName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        TextField(key.displayName, text: binding(for: key), axis: .vertical)
                            .textFieldStyle(.roundedBorder)
                            .accessibilityIdentifier("editorField_\(key.rawValue)")
                    }
                }
                if let error = model.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .accessibilityIdentifier("editorError")
                }
            }
            .padding()
        }
        .navigationTitle("手动输入")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            actionBar
        }
        .onAppear {
            model.beginEditing()
        }
    }

    private var actionBar: some View {
        HStack(spacing: 12) {
            Button("取消") {
                onCancel()
            }
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier("editorCancelButton")

            Button {
                Task { await save() }
            } label: {
                if isSaving {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else {
                    Text("保存")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(!model.canSaveDraft || isSaving)
            .accessibilityIdentifier("editorSaveButton")
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.bar)
    }

    private func save() async {
        isSaving = true
        let saved = await model.saveDraft()
        isSaving = false
        if saved {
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
