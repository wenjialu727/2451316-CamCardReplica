import Combine
import Foundation

/// W4 confirmation flow (Feature 6, T11): owns the editable draft derived from
/// the extraction result, exposes which fields need review, and persists only
/// after the user confirms. Nothing is written to the repository before save().
@MainActor
public final class ScanConfirmViewModel: ObservableObject {
    @Published public private(set) var isSaving = false
    @Published public private(set) var saved = false
    @Published public private(set) var errorMessage: String?

    @Published public var draftName = ""
    @Published public var draftCompany = ""
    @Published public var draftJobTitle = ""
    @Published public var draftDepartment = ""
    @Published public var draftMobile = ""
    @Published public var draftPhone = ""
    @Published public var draftFax = ""
    @Published public var draftEmail = ""
    @Published public var draftEmail2 = ""
    @Published public var draftWebsite = ""
    @Published public var draftAddress = ""
    @Published public var draftNotes = ""

    private var extraction: FieldExtractionResult
    private let repository: any CardRepository

    /// The raw OCR state (T07) kept reachable from the confirmation UI.
    public private(set) var ocr: OcrResult

    public init(extraction: FieldExtractionResult, ocr: OcrResult, repository: any CardRepository) {
        self.extraction = extraction
        self.ocr = ocr
        self.repository = repository
        syncDraft(from: extraction.card)
    }

    /// Fields whose extraction confidence is low or that were dictionary-corrected.
    public var reviewFields: [ExtractedField] {
        extraction.needsReview
    }

    public var hasUnmatchedLines: Bool {
        !extraction.unmatchedLines.isEmpty
    }

    public var unmatchedLines: [String] {
        extraction.unmatchedLines
    }

    public var warnings: [String] {
        extraction.warnings
    }

    /// Replace the extraction after an in-place rotation; re-syncs the draft.
    public func reload(extraction: FieldExtractionResult, ocr: OcrResult) {
        self.extraction = extraction
        self.ocr = ocr
        syncDraft(from: extraction.card)
    }

    /// Saving an entirely empty card is a user error, not a feature (T09 spirit):
    /// require at least a name or a company before persisting.
    public var canSave: Bool {
        !Self.trimmed(draftName).isEmpty || !Self.trimmed(draftCompany).isEmpty
    }

    /// T11: persist the confirmed card. Returns true and marks `saved` so the
    /// navigation stack can pop back to the holder.
    @discardableResult
    public func save(originalImageFileName: String? = nil, processedImageFileName: String? = nil) async -> Bool {
        guard canSave else {
            errorMessage = "请至少填写姓名或公司后再保存"
            return false
        }
        isSaving = true
        defer { isSaving = false }

        let card = BusinessCard(
            name: Self.trimmed(draftName),
            company: Self.trimmed(draftCompany),
            jobTitle: Self.trimmed(draftJobTitle),
            department: Self.trimmed(draftDepartment),
            mobile: Self.trimmed(draftMobile),
            phone: Self.trimmed(draftPhone),
            fax: Self.trimmed(draftFax),
            email: Self.trimmed(draftEmail),
            email2: Self.trimmed(draftEmail2),
            website: Self.trimmed(draftWebsite),
            address: Self.trimmed(draftAddress),
            notes: Self.trimmed(draftNotes),
            originalImageFileName: originalImageFileName,
            processedImageFileName: processedImageFileName
        )
        do {
            try await repository.save(card)
            saved = true
            errorMessage = nil
            return true
        } catch {
            errorMessage = "保存失败：\(error.localizedDescription)"
            return false
        }
    }

    public func dismissError() {
        errorMessage = nil
    }

    private func syncDraft(from card: BusinessCard) {
        draftName = card.name
        draftCompany = card.company
        draftJobTitle = card.jobTitle
        draftDepartment = card.department
        draftMobile = card.mobile
        draftPhone = card.phone
        draftFax = card.fax
        draftEmail = card.email
        draftEmail2 = card.email2
        draftWebsite = card.website
        draftAddress = card.address
        draftNotes = card.notes
    }

    private static func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
