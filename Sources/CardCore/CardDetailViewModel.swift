import Combine
import Foundation

/// Owns a single card's detail state: display, editing (T11/T14), tags,
/// notes and deletion (T17). Draft fields keep edits off the saved record
/// until the user confirms.
@MainActor
public final class CardDetailViewModel: ObservableObject {
    @Published public private(set) var card: BusinessCard
    @Published public private(set) var isEditing = false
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

    private let repository: any CardRepository

    public init(card: BusinessCard, repository: any CardRepository) {
        self.card = card
        self.repository = repository
        syncDraftFromCard()
    }

    public var displayName: String { card.displayName }
    public var summaryLine: String { card.summaryLine }

    /// Same guard as the confirmation page: an all-empty card is a user error.
    public var canSaveDraft: Bool {
        !Self.trimmed(draftName).isEmpty || !Self.trimmed(draftCompany).isEmpty
    }

    public var sortedTags: [String] {
        card.tags.sorted()
    }

    public func beginEditing() {
        syncDraftFromCard()
        isEditing = true
        errorMessage = nil
    }

    public func cancelEditing() {
        isEditing = false
        errorMessage = nil
    }

    /// T14/T17: dismiss the error banner after the user acknowledges it.
    public func dismissError() {
        errorMessage = nil
    }

    /// T11/T14: persist manual corrections. Returns false and surfaces the error
    /// when the repository rejects the write.
    @discardableResult
    public func saveDraft() async -> Bool {
        guard canSaveDraft else {
            errorMessage = "姓名与公司不能同时为空"
            return false
        }
        var updated = card
        updated.name = Self.trimmed(draftName)
        updated.company = Self.trimmed(draftCompany)
        updated.jobTitle = Self.trimmed(draftJobTitle)
        updated.department = Self.trimmed(draftDepartment)
        updated.mobile = Self.trimmed(draftMobile)
        updated.mobile2 = Self.trimmed(draftMobile2)
        updated.phone = Self.trimmed(draftPhone)
        updated.phone2 = Self.trimmed(draftPhone2)
        updated.fax = Self.trimmed(draftFax)
        updated.email = Self.trimmed(draftEmail)
        updated.email2 = Self.trimmed(draftEmail2)
        updated.website = Self.trimmed(draftWebsite)
        updated.address = Self.trimmed(draftAddress)
        updated.notes = Self.trimmed(draftNotes)

        do {
            try await repository.save(updated)
            card = updated
            isEditing = false
            errorMessage = nil
            return true
        } catch {
            errorMessage = "保存失败：\(error.localizedDescription)"
            return false
        }
    }

    /// T17.
    @discardableResult
    public func deleteCard() async -> Bool {
        do {
            try await repository.delete(id: card.id)
            return true
        } catch {
            errorMessage = "删除失败：\(error.localizedDescription)"
            return false
        }
    }

    /// T16: assign a tag to the card (unique, trimmed).
    @discardableResult
    public func addTag(_ tag: String) async -> Bool {
        let normalized = Self.trimmed(tag)
        guard !normalized.isEmpty else { return false }
        var updated = card
        updated.tags.insert(normalized)
        return await persist(updated)
    }

    /// T16: remove a tag (case-insensitive match on the saved value).
    @discardableResult
    public func removeTag(_ tag: String) async -> Bool {
        var updated = card
        let normalized = Self.trimmed(tag).lowercased()
        guard !normalized.isEmpty else { return false }
        let remaining = updated.tags.filter { $0.lowercased() != normalized }
        guard remaining.count != updated.tags.count else { return false }
        updated.tags = remaining
        return await persist(updated)
    }

    private func persist(_ updated: BusinessCard) async -> Bool {
        do {
            try await repository.save(updated)
            card = updated
            errorMessage = nil
            return true
        } catch {
            errorMessage = "保存失败：\(error.localizedDescription)"
            return false
        }
    }

    private func syncDraftFromCard() {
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
