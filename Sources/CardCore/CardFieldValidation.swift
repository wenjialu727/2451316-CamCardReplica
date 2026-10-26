import Foundation

/// Deterministic field validation for structured contact data.
/// Empty values are always valid: cards legitimately miss fields (T09),
/// and the system must never fabricate content that is not on the card.
public enum CardFieldValidation {

    /// Empty, or a well-formed email address (local@domain, domain has a dot
    /// and a TLD of at least 2 letters, no leading/trailing/consecutive dots).
    public static func isValidEmail(_ value: String) -> Bool {
        let v = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !v.isEmpty else { return true }

        let parts = v.split(separator: "@", maxSplits: 1, omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, !parts[1].isEmpty else { return false }
        let domain = parts[1]
        guard !domain.hasPrefix("."), !domain.hasSuffix("."), !domain.contains("..") else { return false }
        guard let dotIndex = domain.lastIndex(of: ".") else { return false }
        let tld = domain[domain.index(after: dotIndex)...]
        guard tld.count >= 2 else { return false }

        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._%+-")
        return parts[0].unicodeScalars.allSatisfy { allowed.contains($0) }
            && domain.unicodeScalars.allSatisfy { allowed.contains($0) }
    }

    /// Empty, or a plausible phone number (digits, plus, parentheses, dashes, dots, spaces).
    public static func isValidPhone(_ value: String) -> Bool {
        let v = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !v.isEmpty else { return true }

        let allowed = CharacterSet(charactersIn: "0123456789+()-. ")
        guard v.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return false }
        return v.rangeOfCharacter(from: .decimalDigits) != nil
    }

    /// Empty, or a plausible website: no whitespace, contains a single dot with
    /// a TLD of >= 2 letters, no leading/trailing/consecutive dots.
    public static func isValidWebsite(_ value: String) -> Bool {
        let v = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !v.isEmpty else { return true }
        guard !v.contains(" ") else { return false }

        let host = v
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
        guard !host.hasPrefix("."), !host.hasSuffix("."), !host.contains("..") else { return false }
        guard let dotIndex = host.lastIndex(of: ".") else { return false }
        let tld = host[host.index(after: dotIndex)...]
        return tld.count >= 2
    }
}
