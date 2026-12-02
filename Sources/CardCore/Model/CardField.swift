import Foundation

/// Canonical field identifiers for a business card. Used by extraction,
/// validation and UI form code so field names stay consistent across layers.
public enum CardField: String, CaseIterable, Codable, Sendable {
    case name
    case company
    case jobTitle
    case department
    case mobile
    case mobile2
    case phone
    case phone2
    case fax
    case email
    case email2
    case website
    case address
    case tags
    case notes
}
