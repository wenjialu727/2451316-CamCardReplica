import Foundation

/// Deterministic vCard 3.0 encoder (Feature 10, T19). Pure Foundation so the
/// field mapping and escaping rules are unit-testable without Contacts.
public enum VCardBuilder {

    /// Encodes one or more cards into a single VCF document (CRLF line breaks).
    public static func vCard(_ cards: [BusinessCard]) -> String {
        cards.map(vCard).joined(separator: "\r\n")
    }

    public static func vCard(_ card: BusinessCard) -> String {
        var lines: [String] = []
        lines.append("BEGIN:VCARD")
        lines.append("VERSION:3.0")

        let fullName = card.name.isEmpty ? card.company : card.name
        lines.append("FN:\(escape(fullName))")
        if !card.name.isEmpty {
            lines.append("N:\(escape(card.name));;;;")
        }
        if !card.company.isEmpty {
            lines.append("ORG:\(escape(card.company))")
        }
        if !card.jobTitle.isEmpty {
            lines.append("TITLE:\(escape(card.jobTitle))")
        }
        if !card.mobile.isEmpty {
            lines.append("TEL;TYPE=CELL:\(escape(card.mobile))")
        }
        if !card.mobile2.isEmpty {
            lines.append("TEL;TYPE=CELL:\(escape(card.mobile2))")
        }
        if !card.phone.isEmpty {
            lines.append("TEL;TYPE=WORK:\(escape(card.phone))")
        }
        if !card.phone2.isEmpty {
            lines.append("TEL;TYPE=WORK:\(escape(card.phone2))")
        }
        if !card.fax.isEmpty {
            lines.append("TEL;TYPE=FAX:\(escape(card.fax))")
        }
        if !card.email.isEmpty {
            lines.append("EMAIL:\(escape(card.email))")
        }
        if !card.email2.isEmpty {
            lines.append("EMAIL:\(escape(card.email2))")
        }
        if !card.address.isEmpty {
            lines.append("ADR;TYPE=WORK:;;\(escape(card.address));;;;")
        }
        lines.append("END:VCARD")
        return lines.joined(separator: "\r\n")
    }

    /// vCard 3.0 text escaping: backslash, newline, comma, semicolon.
    public static func escape(_ value: String) -> String {
        var result = ""
        for character in value {
            switch character {
            case "\\": result += "\\\\"
            case "\n": result += "\\n"
            case ",": result += "\\,"
            case ";": result += "\\;"
            default: result.append(character)
            }
        }
        return result
    }
}
