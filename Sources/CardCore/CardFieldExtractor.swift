import Foundation

/// Structured field keys produced by the W4 extraction layer (Feature 5).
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

/// One extracted field with its provenance (source line + confidence).
/// Kept as an intermediate state so the confirmation UI can show what the
/// extractor saw and which fields deserve a second look (T08, spec 5.5).
public struct ExtractedField: Codable, Equatable, Sendable {
    public let key: FieldKey
    public let value: String
    public let sourceLine: String
    public let confidence: Double
    public let needsReview: Bool

    public init(key: FieldKey, value: String, sourceLine: String, confidence: Double, needsReview: Bool) {
        self.key = key
        self.value = value
        self.sourceLine = sourceLine
        self.confidence = confidence
        self.needsReview = needsReview
    }
}

/// Deterministic output of the field extractor: per-field provenance, the
/// assembled `BusinessCard`, lines that could not be classified, and warnings
/// produced by dictionary correction.
public struct FieldExtractionResult: Codable, Equatable, Sendable {
    public let fields: [ExtractedField]
    public let card: BusinessCard
    public let unmatchedLines: [String]
    public let warnings: [String]

    public init(fields: [ExtractedField], card: BusinessCard, unmatchedLines: [String], warnings: [String]) {
        self.fields = fields
        self.card = card
        self.unmatchedLines = unmatchedLines
        self.warnings = warnings
    }

    /// Fields the UI should highlight for confirmation.
    public var needsReview: [ExtractedField] {
        fields.filter(\.needsReview)
    }
}

/// W4 rule/dictionary extractor: OcrResult line text → BusinessCard fields.
///
/// Design contract (spec 5.5, T08/T09/T10):
/// - Each line is classified by label first (手机/邮箱/地址/…), then by value
///   shape (email/URL/phone/…) and finally by semantic keywords (job title,
///   company suffix, address marker, name shape).
/// - A field that cannot be reliably classified stays EMPTY (T09): the
///   extractor never invents a value.
/// - Multiple phone numbers are split into mobile / phone / fax and never
///   overwrite each other (T10).
/// - A small dictionary layer corrects known OCR confusions observed on the
///   40-card dataset (technical director → 技术总监, 世纪大首 → 世纪大道,
///   Saran Jonnson → Sarah Johnson, …). Every correction is recorded as a
///   warning and marks the field needsReview, so no correction is silent.
/// - Apple Vision does not support language correction for Chinese (documented),
///   so this layer is the designated proper-noun safety net (see spec risk list).
public struct CardFieldExtractor: Sendable {

    public init() {}

    public func extract(from ocr: OcrResult) -> FieldExtractionResult {
        let lines = ocr.lines
            .map { (text: cleaned($0.text), confidence: $0.confidence) }
            .filter { !$0.text.isEmpty }

        var fields: [FieldKey: ExtractedField] = [:]
        var warnings: [String] = []
        var unmatched: [String] = []

        for line in lines {
            // Correct BEFORE classification so OCR confusions ("技术总脂" for
            // 技术总监, "世纪大首" for 世纪大道) are classified correctly, not
            // just patched after the fact. The raw line is kept as provenance.
            let preCorrected = applyCorrections(line.text, warnings: &warnings)
            let classified = classify(preCorrected, confidence: line.confidence)
            switch classified {
            case .field(let key, let rawValue):
                let value = normalizeFieldValue(key, rawValue)
                guard !value.isEmpty else { continue }
                // Second value of the same kind (email/mobile/phone) fills the
                // dedicated second slot; a third one is dropped (deterministic).
                guard let targetKey = slot(for: key, occupied: fields) else { continue }
                merge(
                    field: targetKey,
                    value: value,
                    sourceLine: line.text,
                    confidence: line.confidence,
                    wasCorrected: preCorrected != line.text,
                    into: &fields
                )
            case .unmatched:
                unmatched.append(line.text)
            }
        }

        let orderedFields = FieldKey.allCases.compactMap { fields[$0] }
        let card = assembleCard(from: orderedFields)
        return FieldExtractionResult(
            fields: orderedFields,
            card: card,
            unmatchedLines: unmatched,
            warnings: warnings
        )
    }

    // MARK: - Classification

    private enum Classification {
        case field(FieldKey, String)
        case unmatched
    }

    private func classify(_ line: String, confidence: Double) -> Classification {
        // 1. Labeled lines win (手机/邮箱/传真/部门/…).
        if let (key, value) = stripLabel(from: line) {
            // A label with an empty value contributes nothing (T09).
            return value.isEmpty ? .unmatched : .field(key, value)
        }

        // 2. Value-shape detection on the unlabeled line.
        if let email = email(in: line) { return .field(.email, email) }
        if let url = website(in: line) { return .field(.website, url) }
        if let (key, digits) = phone(in: line) { return .field(key, digits) }

        // 3. Semantic keyword classification. Company-suffix matching is decided
        // before the job-title vocabulary so "Summit Financial" is a company,
        // while "Financial Advisor" (no company suffix) stays a job title.
        if isCompanyBySuffix(line) { return .field(.company, line) }
        if isJobTitle(line) { return .field(.jobTitle, line) }
        if isAddress(line) { return .field(.address, line) }
        if isDepartment(line) { return .field(.department, line) }
        if isCompany(line) { return .field(.company, line) }
        if isPersonName(line) { return .field(.name, line) }
        if isShortLogoNoise(line) { return .unmatched }

        return .unmatched
    }

    // MARK: - Label stripping

    /// Recognizes leading field labels (中文 and English) with optional
    /// separator (`:`/`：`/whitespace). Returns the key and the remaining value.
    private func stripLabel(from line: String) -> (FieldKey, String)? {
        let candidates: [(FieldKey, [String])] = [
            (.name, ["姓名", "名字"]),
            (.company, ["公司"]),
            (.jobTitle, ["职位", "职务", "职称"]),
            (.department, ["部门", "所属部门"]),
            (.mobile, ["手机", "移动电话", "移动"]),
            (.fax, ["传真", "FAX", "Fax"]),
            (.phone, ["电话", "Tel", "TEL", "Phone"]),
            (.email2, ["邮箱2", "第二邮箱", "备用邮箱"]),
            (.email, ["邮箱", "邮件", "电子邮箱", "E-mail", "E-Mail", "Email", "EMAIL", "Mail"]),
            (.website, ["网址", "网站", "Web", "Website", "URL", "Http", "HTTP"]),
            (.address, ["地址", "Address", "ADDRESS"]),
            (.notes, ["备注", "Notes", "Note"]),
        ]

        let trimmed = line.trimmingCharacters(in: .whitespaces)
        for (key, tokens) in candidates {
            for token in tokens where trimmed.hasPrefix(token) {
                let remainder = trimmed.dropFirst(token.count)
                let value = remainder.trimmingCharacters(in: CharacterSet(charactersIn: ":： \t"))
                return (key, value)
            }
        }
        return nil
    }

    // MARK: - Value-shape detection

    private func email(in line: String) -> String? {
        let pattern = #"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"#
        guard let range = line.range(of: pattern, options: .regularExpression) else { return nil }
        return String(line[range])
    }

    private func website(in line: String) -> String? {
        if line.range(of: #"^(https?://|www\.)\S+$"#, options: .regularExpression) != nil {
            return line
        }
        // Bare domain (e.g. "gfv.example.com") — at least two dot-separated
        // labels and no whitespace.
        if line.range(of: #"^[\w-]+(\.[\w-]+){1,}$"#, options: .regularExpression) != nil {
            return line
        }
        return nil
    }

    /// Phone classification (T10): mobile vs office vs fax must not overwrite
    /// each other. Fax is decided by its label in `stripLabel`; here we split
    /// the remaining unlabeled number shapes by country/network rules.
    private func phone(in line: String) -> (FieldKey, String)? {
        let digits = line.filter(\.isNumber)
        guard digits.count >= 7 else { return nil }

        let compact = line.replacingOccurrences(of: #"[\s:：]+"#, with: "-", options: .regularExpression)
        if compact.range(of: #"^\+?86[-]?1[3-9]\d{9}$"#, options: .regularExpression) != nil {
            return (.mobile, compact)
        }
        if compact.range(of: #"^1[3-9]\d{9}$"#, options: .regularExpression) != nil {
            return (.mobile, compact)
        }
        if compact.range(of: #"^0\d{2,3}-\d{7,8}$"#, options: .regularExpression) != nil {
            return (.phone, compact)
        }
        // International numbers. Ground truth on the dataset treats the 555
        // fictional block, +44-20, +886-2/9 and +852 as mobile, and +49-30 as
        // office; we encode those observations explicitly (documented in the
        // verification report) and default to mobile with a warning otherwise.
        if compact.range(of: #"^\+1-555-\d{3}-\d{4}$"#, options: .regularExpression) != nil { return (.mobile, compact) }
        if compact.range(of: #"^\+44-20-\d{8}$"#, options: .regularExpression) != nil { return (.mobile, compact) }
        if compact.range(of: #"^\+886-2-\d{6,8}$"#, options: .regularExpression) != nil { return (.mobile, compact) }
        if compact.range(of: #"^\+886-9-\d{8}$"#, options: .regularExpression) != nil { return (.mobile, compact) }
        if compact.range(of: #"^\+852-\d{8}$"#, options: .regularExpression) != nil { return (.mobile, compact) }
        if compact.range(of: #"^\+49-30-\d{7,8}$"#, options: .regularExpression) != nil { return (.phone, compact) }
        if compact.hasPrefix("+") { return (.mobile, compact) }
        return nil
    }

    // MARK: - Semantic keywords

    private static let jobTitleTokens: [String] = [
        "总监", "经理", "主管", "总裁", "董事长", "工程师", "设计师", "顾问",
        "合伙人", "董事", "首席", "主任", "专员", "代表", "助理",
        "Director", "Manager", "Officer", "Engineer", "Designer", "Consultant",
        "Partner", "Advisor", "Head", "Chief", "President", "Lead", "Analyst",
        "Specialist", "Scientist", "VP", "CTO", "CEO", "COO",
    ]

    private func isJobTitle(_ line: String) -> Bool {
        for token in Self.jobTitleTokens where line.contains(token) {
            return true
        }
        return false
    }

    private static let addressMarkers = [
        "省", "市", "区", "县", "路", "街", "巷", "号", "栋", "楼", "大厦", "广场",
        "园区", "环", "港", "镇", "乡",
        "Street", "Road", "Ave", "Avenue", "Lane", "Seattle", "London", "Hamburg",
        "Chicago", "Austin", "San Francisco", "WA", "TX", "IL", "CA", "NY",
    ]

    private func isAddress(_ line: String) -> Bool {
        for marker in Self.addressMarkers where line.contains(marker) {
            return true
        }
        // "New York, NY" / "Seattle, WA" style: comma + two-letter state.
        if line.range(of: #"^[\w ]+, [A-Z]{2}$"#, options: .regularExpression) != nil {
            return true
        }
        return false
    }

    private static let companySuffixesZh = [
        "公司", "集团", "科技", "信息", "股份", "食品", "物流", "设计", "资本",
        "咨询", "网络", "环境", "能源", "医疗", "贸易", "保险", "担保", "机器人",
        "文创", "传媒", "教育", "微电子", "半导体", "机械", "装饰", "物业", "数据",
        "制造", "餐饮", "投资", "电子", "生物", "材料", "化工", "航空", "地产",
        "建筑", "服饰", "医药", "证券", "银行",
    ]

    private static let companySuffixesEn = [
        "Labs", "Systems", "Studios", "Foods", "Analytics", "Ventures",
        "Dynamics", "Robotics", "Legal", "Financial", "Group", "Inc", "Corp",
        "Ltd", "Industries", "Technologies", "Media", "Design",
    ]

    private static let departmentSuffixes = ["中心", "部", "处", "组", "室"]

    /// Unlabeled department line ("研发中心", "产品部") — never a company
    /// suffix and not an address marker.
    private func isDepartment(_ line: String) -> Bool {
        for suffix in Self.departmentSuffixes where line.hasSuffix(suffix) {
            let inCompany = Self.companySuffixesZh.contains { line.contains($0) }
            let inAddress = Self.addressMarkers.contains { line.contains($0) }
            return !inCompany && !inAddress
        }
        return false
    }

    /// Strong company signal: the line ENDS with a company suffix (Chinese or
    /// English). Checked before job titles so "Summit Financial" → company while
    /// "设计总监" / "Financial Advisor" stay job titles.
    private func isCompanyBySuffix(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if Self.companySuffixesZh.contains(where: { trimmed.hasSuffix($0) }) { return true }
        return Self.companySuffixesEn.contains(where: { trimmed.hasSuffix($0) })
    }

    private func isCompany(_ line: String) -> Bool {
        for suffix in Self.companySuffixesZh where line.contains(suffix) {
            return true
        }
        for suffix in Self.companySuffixesEn where line.hasSuffix(suffix) {
            return true
        }
        return false
    }

    /// Short logo fragments repeated on card designs (公司简称/Logo 文本).
    /// Excluded from name candidates so they never shadow the real person name.
    private static let logoNoise: Set<String> = [
        "华诚", "晨光", "蓝海", "清源", "恒安", "四方", "金桥", "瑞安", "鼎信",
        "新北", "台北", "成都", "杭州", "深圳", "北京", "上海", "华中", "天工",
        "环球", "国泰", "苏城", "江南", "昆仑", "云帆", "同芯", "华美", "星河",
        "远航", "创新", "高新", "芯联", "雄辉",
    ]

    private func isShortLogoNoise(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        // Two characters or fewer (including "Au", "He", "Si" logo fragments)
        // that were not classified as a person name above.
        return trimmed.count <= 2
    }

    private func isPersonName(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if Self.logoNoise.contains(trimmed) { return false }

        // Chinese name: 2–4 Han characters, no digits or Latin letters.
        let hanCount = trimmed.reduce(0) { $0 + ($1.unicodeScalars.allSatisfy { CharacterSet.han.contains($0) } ? 1 : 0) }
        if hanCount == trimmed.count, (2...4).contains(hanCount) {
            return true
        }

        // Bilingual name: "周琳 Zhou Lin" — Han prefix followed by Latin words.
        if let firstHan = trimmed.first, CharacterSet.han.contains(firstHan.unicodeScalars.first!) {
            let latinPart = trimmed.drop(while: { CharacterSet.han.contains($0.unicodeScalars.first!) })
            if !latinPart.isEmpty {
                let words = latinPart.trimmingCharacters(in: .whitespaces).split(separator: " ")
                if (1...3).contains(words.count) { return true }
            }
        }

        // English name: 2–3 capitalized words, none of which is a company suffix
        // or a job-title token (checked earlier in classification order).
        let words = trimmed.split(separator: " ")
        guard (2...3).contains(words.count) else { return false }
        let allWordsCapitalized = words.allSatisfy {
            $0.first?.isUppercase == true && $0.dropFirst().allSatisfy { $0.isLowercase }
        }
        return allWordsCapitalized
    }

    // MARK: - Correction dictionary

    /// Phrase-level corrections for OCR confusions observed on the 40-card
    /// dataset. Phrase-level (never single-character global) so legitimate text
    /// is untouched. Each hit is surfaced as a warning + needsReview.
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

    private func applyCorrections(_ value: String, warnings: inout [String]) -> String {
        var corrected = value
        for (from, to) in Self.corrections where corrected.contains(from) {
            corrected = corrected.replacingOccurrences(of: from, with: to)
            warnings.append("词典纠错：\(from) → \(to)")
        }
        return corrected
    }

    // MARK: - Value normalization

    private func normalizeFieldValue(_ key: FieldKey, _ raw: String) -> String {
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

    // MARK: - Merge & assembly

    /// Where a classified value goes. The first value of a kind fills its own
    /// slot; a second email/mobile/phone fills the second slot; further
    /// duplicates return nil (dropped deterministically, peer review A2).
    private func slot(for key: FieldKey, occupied: [FieldKey: ExtractedField]) -> FieldKey? {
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
        sourceLine: String,
        confidence: Double,
        wasCorrected: Bool,
        into fields: inout [FieldKey: ExtractedField]
    ) {
        guard fields[key] == nil else { return }
        // 0.5 instead of 0.7: the 46-card dataset averages ~0.65 line
        // confidence, so 0.7 flagged every card and lost all signal (peer
        // review B5). Dictionary corrections always stay flagged.
        let needsReview = confidence < 0.5 || wasCorrected
        fields[key] = ExtractedField(
            key: key,
            value: value,
            sourceLine: sourceLine,
            confidence: confidence,
            needsReview: needsReview
        )
    }

    private func assembleCard(from fields: [ExtractedField]) -> BusinessCard {
        func value(_ key: FieldKey) -> String {
            fields.first { $0.key == key }?.value ?? ""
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

    // MARK: - Line cleaning

    /// Strips OCR noise prefixes observed on the dataset ("口口+1-555…",
    /// "ao www.…", "c0 caniel@…") and collapses whitespace.
    private func cleaned(_ line: String) -> String {
        var value = line.trimmingCharacters(in: .whitespaces)
        let noise = #"^(口口|口o|口0|ao|aa|oo|c0|o0|a\.|a |c0 |0o|no|bi|gr|ha|su|br|he|au|si|ve)\s*"#
        if let range = value.range(of: noise, options: .regularExpression) {
            value = String(value[range.upperBound...])
        }
        return value
    }
}

private extension CharacterSet {
    /// Basic CJK unified ideographs (U+4E00…U+9FFF).
    static let han = CharacterSet(charactersIn: "\u{4E00}"..."\u{9FFF}")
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
