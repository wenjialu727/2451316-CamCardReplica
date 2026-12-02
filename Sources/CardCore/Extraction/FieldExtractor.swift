import Foundation

/// Rule/dictionary extractor: OcrResult line text → BusinessCard fields.
///
/// Design contract (spec 5.5, T08/T09/T10):
/// - Rules run in a fixed order: label → email → website → phone → company
///   suffix → job title → address → department → company → name → logo noise.
///   The first hit wins.
/// - Every written value is traceable: the normalized text must appear in the
///   raw OCR line, unless it was produced by the correction dictionary.
///   Untraceable values are dropped and recorded in `untraceable` (T09).
/// - Multiple phone numbers fill mobile / mobile2 / phone / phone2 / fax and
///   never overwrite each other; the third value of a kind is dropped with a
///   warning (T10).
public struct CardFieldExtractor: Sendable {
    private let rules: [any ExtractionRule]

    public init() {
        self.init(rules: [
            LabelRule(),
            EmailRule(),
            WebsiteRule(),
            PhoneRule(),
            CompanySuffixRule(),
            JobTitleRule(),
            AddressRule(),
            DepartmentRule(),
            CompanyRule(),
            NameRule(),
            // Terminal rule: never matches, documents that short fragments are
            // logo noise rather than names.
            LogoNoiseRule(),
        ])
    }

    /// Injection point for tests (e.g. a rule that deliberately returns a value
    /// missing from the source line, to exercise the provenance guard).
    init(rules: [any ExtractionRule]) {
        self.rules = rules
    }

    /// Rule class names in evaluation order, for tests and diagnostics.
    public var ruleOrder: [String] {
        rules.map { String(describing: type(of: $0)) }
    }

    public func extract(from ocr: OcrResult) -> FieldExtractionResult {
        var fields: [FieldKey: ExtractedValue] = [:]
        var warnings: [String] = []
        var unmatched: [String] = []
        var untraceable: [String] = []

        // Indices must address the ORIGINAL `OcrResult.lines`; empty lines are
        // skipped but never renumbered (provenance contract).
        for (index, rawLine) in ocr.lines.enumerated() {
            let text = Normalization.cleaned(rawLine.text)
            guard !text.isEmpty else { continue }

            // Correct BEFORE classification so OCR confusions ("技术总脂" for
            // 技术总监) are classified correctly. The raw line stays as provenance.
            let preCorrected = Normalization.applyCorrections(text, warnings: &warnings)
            let corrected = preCorrected != text

            guard let match = classify(preCorrected) else {
                unmatched.append(text)
                continue
            }
            // A label with an empty value contributes nothing (T09).
            guard !match.value.isEmpty else {
                unmatched.append(text)
                continue
            }

            let value = Normalization.normalizeFieldValue(match.field, match.value)
            guard !value.isEmpty else { continue }

            guard let targetKey = slot(for: match.field, occupied: fields) else {
                warnings.append("同类字段超出槽位：\(match.field.rawValue) 的第三个值被丢弃")
                continue
            }

            if !corrected, !Normalization.traceable(value, in: rawLine.text) {
                untraceable.append(value)
                warnings.append("无法溯源：\(value)（来源行：\(rawLine.text)）")
                continue
            }

            merge(
                field: targetKey,
                value: value,
                rawLine: rawLine.text,
                sourceLineIndex: index,
                confidence: rawLine.confidence,
                corrected: corrected,
                into: &fields
            )
        }

        let orderedFields = FieldKey.allCases.compactMap { fields[$0] }
        let card = assembleCard(from: orderedFields)
        return FieldExtractionResult(
            fields: orderedFields,
            card: card,
            unmatchedLines: unmatched,
            warnings: warnings,
            untraceable: untraceable
        )
    }

    // MARK: - Classification

    private func classify(_ line: String) -> RuleMatch? {
        for rule in rules {
            if let match = rule.match(line: line, confidence: 0) {
                return match
            }
        }
        return nil
    }

    // MARK: - Merge & assembly

    /// Where a classified value goes. The first value of a kind fills its own
    /// slot; a second email/mobile/phone fills the second slot; further
    /// duplicates return nil (dropped deterministically, peer review A2).
    private func slot(for key: FieldKey, occupied: [FieldKey: ExtractedValue]) -> FieldKey? {
        guard occupied[key] != nil else { return key }
        switch key {
        case .email: return occupied[.email2] == nil ? .email2 : nil
        case .mobile: return occupied[.mobile2] == nil ? .mobile2 : nil
        case .phone: return occupied[.phone2] == nil ? .phone2 : nil
        default: return nil
        }
    }

    /// First non-empty classification wins per field; later duplicates are
    /// ignored (deterministic, no overwriting).
    private func merge(
        field key: FieldKey,
        value: String,
        rawLine: String,
        sourceLineIndex: Int,
        confidence: Double,
        corrected: Bool,
        into fields: inout [FieldKey: ExtractedValue]
    ) {
        guard fields[key] == nil else { return }
        // 0.5 instead of 0.7: the 46-card dataset averages ~0.65 line
        // confidence, so 0.7 flagged every card and lost all signal (peer
        // review B5). Dictionary corrections always stay flagged.
        let needsReview = confidence < 0.5 || corrected
        fields[key] = ExtractedValue(
            field: key,
            text: value,
            rawLine: rawLine,
            sourceLineIndex: sourceLineIndex,
            confidence: confidence,
            corrected: corrected,
            needsReview: needsReview
        )
    }

    private func assembleCard(from fields: [ExtractedValue]) -> BusinessCard {
        func value(_ key: FieldKey) -> String {
            fields.first { $0.field == key }?.text ?? ""
        }
        return BusinessCard(
            name: value(.name),
            company: value(.company),
            jobTitle: value(.jobTitle),
            department: value(.department),
            mobile: value(.mobile),
            mobile2: value(.mobile2),
            phone: value(.phone),
            phone2: value(.phone2),
            fax: value(.fax),
            email: value(.email),
            email2: value(.email2),
            website: value(.website),
            address: value(.address),
            notes: value(.notes)
        )
    }
}
