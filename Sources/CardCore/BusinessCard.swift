import Foundation

/// A structured contact record produced by the "business card digitization"
/// workflow. Deterministic, Sendable and Codable so it can be persisted as-is
/// (Feature 9, T18) and shared across app and test targets without drift.
public struct BusinessCard: Identifiable, Equatable, Hashable, Codable, Sendable {
    public let id: UUID
    public var name: String
    public var company: String
    public var jobTitle: String
    public var department: String
    public var mobile: String
    public var phone: String
    public var fax: String
    public var email: String
    public var email2: String
    public var website: String
    public var address: String
    public var tags: Set<String>
    public var notes: String
    public var originalImageFileName: String?
    public var processedImageFileName: String?
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        name: String = "",
        company: String = "",
        jobTitle: String = "",
        department: String = "",
        mobile: String = "",
        phone: String = "",
        fax: String = "",
        email: String = "",
        email2: String = "",
        website: String = "",
        address: String = "",
        tags: Set<String> = [],
        notes: String = "",
        originalImageFileName: String? = nil,
        processedImageFileName: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.company = company
        self.jobTitle = jobTitle
        self.department = department
        self.mobile = mobile
        self.phone = phone
        self.fax = fax
        self.email = email
        self.email2 = email2
        self.website = website
        self.address = address
        self.tags = tags
        self.notes = notes
        self.originalImageFileName = originalImageFileName
        self.processedImageFileName = processedImageFileName
        self.createdAt = createdAt
    }

    /// Deterministic display name for lists: name, else company, else a neutral placeholder.
    public var displayName: String {
        if !Self.trimmed(name).isEmpty { return Self.trimmed(name) }
        if !Self.trimmed(company).isEmpty { return Self.trimmed(company) }
        return "未命名名片"
    }

    /// Secondary summary line used by card holder rows.
    public var summaryLine: String {
        [Self.trimmed(jobTitle), Self.trimmed(company)]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    /// True when no meaningful content exists on the card (search and UI edge cases).
    public var isEmpty: Bool {
        [name, company, jobTitle, department, mobile, phone, fax, email, email2, website, address, notes]
            .allSatisfy { Self.trimmed($0).isEmpty }
            && tags.isEmpty
            && originalImageFileName == nil
            && processedImageFileName == nil
    }

    /// Fields participating in search (deterministic contract, see CardSearch).
    public var searchableFields: [String] {
        [name, company, jobTitle, department, mobile, phone, fax, email, email2]
    }

    private static func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
