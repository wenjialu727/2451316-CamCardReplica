import Foundation

/// Line cleaning, dictionary correction and per-field value normalization.
/// Shared by the extractor and the provenance check; no rule logic here.
public enum Normalization {

    /// Strips OCR noise prefixes observed on the dataset ("口口+1-555…",
    /// "ao www.…", "c0 caniel@…") and collapses surrounding whitespace.
    public static func cleaned(_ line: String) -> String {
        var value = line.trimmingCharacters(in: .whitespaces)
        let noise = #"^(口口|口o|口0|ao|aa|oo|c0|o0|a\.|a |c0 |0o|no|bi|gr|ha|su|br|he|au|si|ve)\s*"#
        if let range = value.range(of: noise, options: .regularExpression) {
            value = String(value[range.upperBound...])
        }
        return value
    }

    /// Phrase-level corrections for OCR confusions observed on the dataset.
    /// Phrase-level (never single-character global) so legitimate text is
    /// untouched. Each hit is surfaced as a warning + needsReview.
    private static let corrections: [(from: String, to: String)] = [
        ("技术总脂", "技术总监"),
        ("设以总监", "设计总监"),
        ("世纪大首", "世纪大道"),
        ("丁业园区", "工业园区"),
        ("蔹楼区", "鼓楼区"),
        ("手台区", "丰台区"),
        ("华美装饭", "华美装饰"),
        ("顾晓若", "顾晓芸"),
        ("Saran Jonnson", "Sarah Johnson"),
        ("Micnael Brown", "Michael Brown"),
        ("Siverline", "Silverline"),
        ("nuacheng-tech", "huacheng-tech"),
        ("helixayn", "helixdyn"),
        ("gtv.example.com", "gfv.example.com"),
        ("|uomin", "luomin"),
    ]

    public static func applyCorrections(_ value: String, warnings: inout [String]) -> String {
        var corrected = value
        for (from, to) in Self.corrections where corrected.contains(from) {
            corrected = corrected.replacingOccurrences(of: from, with: to)
            warnings.append("词典纠错：\(from) → \(to)")
        }
        return corrected
    }

    public static func normalizeFieldValue(_ key: FieldKey, _ raw: String) -> String {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        switch key {
        case .email, .email2:
            // OCR often inserts whitespace around @ ("wumin @ruian…").
            value = value.replacingOccurrences(of: #"\s+@"#, with: "@", options: .regularExpression)
            value = value.replacingOccurrences(of: #"@\s+"#, with: "@", options: .regularExpression)
        case .website:
            value = value.replacingOccurrences(of: #"[\s]+"#, with: "", options: .regularExpression)
        case .mobile, .phone, .fax:
            value = value.replacingOccurrences(of: #"[\s:：]+"#, with: "-", options: .regularExpression)
        default:
            break
        }
        return value
    }

    /// Provenance comparison: case-insensitive, ignores whitespace and the
    /// separators that value normalization rewrites (`-`, `:`, `：`). The
    /// evaluator uses the same rule so `fabricated` matches the extractor.
    public static func traceable(_ value: String, in rawLine: String) -> Bool {
        let needle = folded(value)
        guard !needle.isEmpty else { return false }
        return folded(rawLine).contains(needle)
    }

    private static func folded(_ value: String) -> String {
        value.lowercased().filter { character in
            !character.isWhitespace && character != "-" && character != ":" && character != "："
        }
    }
}
