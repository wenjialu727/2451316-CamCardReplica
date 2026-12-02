import Foundation

/// Structured field keys produced by the extraction layer (Feature 5).
/// Mirrors the BusinessCard schema plus the optional fields required by spec 5.5.
public enum FieldKey: String, Codable, CaseIterable, Sendable {
    case name, company, jobTitle, department, mobile, mobile2, phone, phone2, fax, email, email2, website, address, notes

    /// The label a confirmation UI shows for this field.
    public var displayName: String {
        switch self {
        case .name: return "姓名"
        case .company: return "公司"
        case .jobTitle: return "职位"
        case .department: return "部门"
        case .mobile: return "手机"
        case .mobile2: return "手机2"
        case .phone: return "电话"
        case .phone2: return "电话2"
        case .fax: return "传真"
        case .email: return "邮箱"
        case .email2: return "邮箱2"
        case .website: return "网址"
        case .address: return "地址"
        case .notes: return "备注"
        }
    }
}

/// One extracted value with machine-checkable provenance: which OCR line it
/// came from (`sourceLineIndex` into `OcrResult.lines`), the raw line text, and
/// whether a dictionary correction produced it (T08/T09).
public struct ExtractedValue: Codable, Equatable, Sendable {
    public let field: FieldKey
    public let text: String
    public let rawLine: String
    public let sourceLineIndex: Int
    public let confidence: Double
    public let corrected: Bool
    public let needsReview: Bool

    /// Compatibility alias for the old `ExtractedField.key`.
    public var key: FieldKey { field }

    public init(
        field: FieldKey,
        text: String,
        rawLine: String,
        sourceLineIndex: Int,
        confidence: Double,
        corrected: Bool,
        needsReview: Bool
    ) {
        self.field = field
        self.text = text
        self.rawLine = rawLine
        self.sourceLineIndex = sourceLineIndex
        self.confidence = confidence
        self.corrected = corrected
        self.needsReview = needsReview
    }
}

/// Deterministic output of the field extractor: per-field provenance, the
/// assembled `BusinessCard`, lines that could not be classified, values that
/// failed the provenance check (never written to a field), and warnings.
public struct FieldExtractionResult: Codable, Equatable, Sendable {
    public let fields: [ExtractedValue]
    public let card: BusinessCard
    public let unmatchedLines: [String]
    public let warnings: [String]
    /// Values rejected because they could not be found in their source line
    /// and were not produced by the correction dictionary (T09).
    public let untraceable: [String]

    public init(
        fields: [ExtractedValue],
        card: BusinessCard,
        unmatchedLines: [String],
        warnings: [String],
        untraceable: [String] = []
    ) {
        self.fields = fields
        self.card = card
        self.unmatchedLines = unmatchedLines
        self.warnings = warnings
        self.untraceable = untraceable
    }

    /// Fields the UI should highlight for confirmation.
    public var needsReview: [ExtractedValue] {
        fields.filter(\.needsReview)
    }
}

public extension BusinessCard {
    /// Field access by structured key — mirrors the extraction contract and is
    /// used by the dataset evaluator when comparing extraction output to GT.
    subscript(key: FieldKey) -> String {
        switch key {
        case .name: return name
        case .company: return company
        case .jobTitle: return jobTitle
        case .department: return department
        case .mobile: return mobile
        case .mobile2: return mobile2
        case .phone: return phone
        case .phone2: return phone2
        case .fax: return fax
        case .email: return email
        case .email2: return email2
        case .website: return website
        case .address: return address
        case .notes: return notes
        }
    }
}
