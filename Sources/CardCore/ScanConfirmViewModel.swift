import Combine
import CoreGraphics
import Foundation

/// Outcome of persisting a scan: `saved` is true only when the card JSON
/// landed; `imageWarning` is set when an image write failed but the card was
/// still saved without that image reference (peer review A3).
public struct ScanSaveOutcome: Equatable, Sendable {
    public let saved: Bool
    public let imageWarning: String?

    public init(saved: Bool, imageWarning: String? = nil) {
        self.saved = saved
        self.imageWarning = imageWarning
    }
}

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
    @Published public var draftMobile2 = ""
    @Published public var draftPhone = ""
    @Published public var draftPhone2 = ""
    @Published public var draftFax = ""
    @Published public var draftEmail = ""
    @Published public var draftEmail2 = ""
    @Published public var draftWebsite = ""
    @Published public var draftAddress = ""
    @Published public var draftNotes = ""

    private var extraction: FieldExtractionResult
    private let repository: any CardRepository
    private let clock: any Clock
    private let identifier: any Identifier

    /// The raw OCR state (T07) kept reachable from the confirmation UI.
    public private(set) var ocr: OcrResult

    public init(
        extraction: FieldExtractionResult,
        ocr: OcrResult,
        repository: any CardRepository,
        clock: any Clock = SystemClock(),
        identifier: any Identifier = UUIDIdentifier()
    ) {
        self.extraction = extraction
        self.ocr = ocr
        self.repository = repository
        self.clock = clock
        self.identifier = identifier
        syncDraft(from: extraction.card)
    }

    /// Fields whose extraction confidence is low or that were dictionary-corrected.
    public var reviewFields: [ExtractedValue] {
        extraction.needsReview
    }

    /// Number of fields flagged for manual review (drives the review banner).
    public var reviewCount: Int {
        reviewFields.count
    }

    /// True when at least one field still needs the user's attention.
    public var hasReview: Bool {
        reviewCount > 0
    }

    /// The extraction provenance for a field, when it was recognized at all.
    public func source(for key: FieldKey) -> ExtractedValue? {
        extraction.fields.first { $0.field == key }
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
            id: identifier.newID(),
            name: Self.trimmed(draftName),
            company: Self.trimmed(draftCompany),
            jobTitle: Self.trimmed(draftJobTitle),
            department: Self.trimmed(draftDepartment),
            mobile: Self.trimmed(draftMobile),
            mobile2: Self.trimmed(draftMobile2),
            phone: Self.trimmed(draftPhone),
            phone2: Self.trimmed(draftPhone2),
            fax: Self.trimmed(draftFax),
            email: Self.trimmed(draftEmail),
            email2: Self.trimmed(draftEmail2),
            website: Self.trimmed(draftWebsite),
            address: Self.trimmed(draftAddress),
            notes: Self.trimmed(draftNotes),
            originalImageFileName: originalImageFileName,
            processedImageFileName: processedImageFileName,
            createdAt: clock.now()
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

    /// Persists the card images first, then the card itself, with the
    /// combination contract from peer review A3:
    /// - card JSON write fails → error, nothing saved, written images removed;
    /// - image write fails → card saved with that reference left nil + warning;
    /// - both succeed → card saved with both references.
    @discardableResult
    public func saveScan(
        originalImage: CGImage,
        correctedImage: CGImage?,
        imageStore: CardImageStore
    ) async -> ScanSaveOutcome {
        guard canSave else {
            _ = await save() // surfaces the empty-draft message
            return ScanSaveOutcome(saved: false)
        }

        var originalName: String?
        var writtenNames: [String] = []
        var imageWarning: String?

        let originalCandidate = identifier.newID().uuidString + ".png"
        do {
            try imageStore.save(originalImage, name: originalCandidate)
            originalName = originalCandidate
            writtenNames.append(originalCandidate)
        } catch {
            imageWarning = "原图保存失败，已保存无图名片"
        }

        var processedName: String?
        if let correctedImage {
            let name = identifier.newID().uuidString + ".png"
            do {
                try imageStore.save(correctedImage, name: name)
                processedName = name
                writtenNames.append(name)
            } catch {
                imageWarning = imageWarning ?? "矫正图保存失败，已保存无矫正图名片"
            }
        }

        let saved = await save(
            originalImageFileName: originalName,
            processedImageFileName: processedName
        )
        guard saved else {
            // The card never landed, so drop the images: no orphan files.
            for name in writtenNames {
                try? imageStore.delete(name: name)
            }
            return ScanSaveOutcome(saved: false)
        }
        return ScanSaveOutcome(saved: true, imageWarning: imageWarning)
    }

    private func syncDraft(from card: BusinessCard) {
        draftName = card.name
        draftCompany = card.company
        draftJobTitle = card.jobTitle
        draftDepartment = card.department
        draftMobile = card.mobile
        draftMobile2 = card.mobile2
        draftPhone = card.phone
        draftPhone2 = card.phone2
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
