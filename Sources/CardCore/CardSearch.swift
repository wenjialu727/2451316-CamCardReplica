import Foundation

/// Single source of truth for search behavior (T15).
/// Case-insensitive, whitespace-trimmed, token-AND matching: every token of the
/// query must match at least one searchable field (name, company, jobTitle,
/// department, mobile, phone, fax, email). An empty query matches everything.
public enum CardSearch {

    public static func matches(_ card: BusinessCard, query: String) -> Bool {
        let tokens = tokens(from: query)
        guard !tokens.isEmpty else { return true }

        let fields = card.searchableFields.map { $0.lowercased() }
        return tokens.allSatisfy { token in
            fields.contains { $0.contains(token) }
        }
    }

    /// Splits on whitespace and common punctuation, lowercases, drops empties.
    public static func tokens(from query: String) -> [String] {
        query.lowercased()
            .split(whereSeparator: { $0.isWhitespace || $0 == "," || $0 == "，" || $0 == "。" })
            .map(String.init)
            .filter { !$0.isEmpty }
    }
}
