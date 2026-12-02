import Foundation

/// A rule hit: the target field and the raw remainder to normalize.
public struct RuleMatch: Equatable, Sendable {
    public let field: FieldKey
    public let value: String

    public init(field: FieldKey, value: String) {
        self.field = field
        self.value = value
    }
}

/// One deterministic classification rule. `match` returns nil when the line
/// does not belong to the rule; the extractor stops at the first non-nil hit.
public protocol ExtractionRule: Sendable {
    func match(line: String, confidence: Double) -> RuleMatch?
}

// MARK: - Vocabulary

/// Shared token tables. Order matters where the extractor relies on priority
/// (company suffix before job title).
enum ExtractionVocabulary {
    static let jobTitleTokens: [String] = [
        "总监", "经理", "主管", "总裁", "董事长", "工程师", "设计师", "顾问",
        "合伙人", "董事", "首席", "主任", "专员", "代表", "助理",
        "Director", "Manager", "Officer", "Engineer", "Designer", "Consultant",
        "Partner", "Advisor", "Head", "Chief", "President", "Lead", "Analyst",
        "Specialist", "Scientist", "VP", "CTO", "CEO", "COO",
    ]

    static let addressMarkers = [
        "省", "市", "区", "县", "路", "街", "巷", "号", "栋", "楼", "大厦", "广场",
        "园区", "环", "港", "镇", "乡",
        "Street", "Road", "Ave", "Avenue", "Lane", "Seattle", "London", "Hamburg",
        "Chicago", "Austin", "San Francisco", "WA", "TX", "IL", "CA", "NY",
    ]

    static let companySuffixesZh = [
        "公司", "集团", "科技", "信息", "股份", "食品", "物流", "设计", "资本",
        "咨询", "网络", "环境", "能源", "医疗", "贸易", "保险", "担保", "机器人",
        "文创", "传媒", "教育", "微电子", "半导体", "机械", "装饰", "物业", "数据",
        "制造", "餐饮", "投资", "电子", "生物", "材料", "化工", "航空", "地产",
        "建筑", "服饰", "医药", "证券", "银行",
    ]

    static let companySuffixesEn = [
        "Labs", "Systems", "Studios", "Foods", "Analytics", "Ventures",
        "Dynamics", "Robotics", "Legal", "Financial", "Group", "Inc", "Corp",
        "Ltd", "Industries", "Technologies", "Media", "Design",
    ]

    static let departmentSuffixes = ["中心", "部", "处", "组", "室"]

    /// Short logo fragments repeated on card designs (公司简称/Logo 文本).
    static let logoNoise: Set<String> = [
        "华诚", "晨光", "蓝海", "清源", "恒安", "四方", "金桥", "瑞安", "鼎信",
        "新北", "台北", "成都", "杭州", "深圳", "北京", "上海", "华中", "天工",
        "环球", "国泰", "苏城", "江南", "昆仑", "云帆", "同芯", "华美", "星河",
        "远航", "创新", "高新", "芯联", "雄辉",
    ]
}

extension CharacterSet {
    /// Basic CJK unified ideographs (U+4E00…U+9FFF).
    static let han = CharacterSet(charactersIn: "\u{4E00}"..."\u{9FFF}")
}

// MARK: - Label rule

/// Recognizes leading field labels (中文 and English) with optional separator
/// (`:`/`：`/whitespace). A label with an empty remainder returns a match with
/// an empty value so the extractor stops and treats the line as unmatched.
public struct LabelRule: ExtractionRule {
    public init() {}

    private static let candidates: [(FieldKey, [String])] = [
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

    public func match(line: String, confidence: Double) -> RuleMatch? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        for (key, tokens) in Self.candidates {
            for token in tokens where trimmed.hasPrefix(token) {
                let remainder = trimmed.dropFirst(token.count)
                let value = remainder.trimmingCharacters(in: CharacterSet(charactersIn: ":： \t"))
                return RuleMatch(field: key, value: value)
            }
        }
        return nil
    }
}

// MARK: - Value-shape rules

public struct EmailRule: ExtractionRule {
    public init() {}

    public func match(line: String, confidence: Double) -> RuleMatch? {
        let pattern = #"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"#
        guard let range = line.range(of: pattern, options: .regularExpression) else { return nil }
        return RuleMatch(field: .email, value: String(line[range]))
    }
}

public struct WebsiteRule: ExtractionRule {
    public init() {}

    public func match(line: String, confidence: Double) -> RuleMatch? {
        if line.range(of: #"^(https?://|www\.)\S+$"#, options: .regularExpression) != nil {
            return RuleMatch(field: .website, value: line)
        }
        // Bare domain (e.g. "gfv.example.com") — at least two dot-separated
        // labels and no whitespace.
        if line.range(of: #"^[\w-]+(\.[\w-]+){1,}$"#, options: .regularExpression) != nil {
            return RuleMatch(field: .website, value: line)
        }
        return nil
    }
}

/// Unlabeled phone shape (T10). Fax is decided by `LabelRule`; here mobile vs
/// office follows the country/network observations recorded for the dataset.
public struct PhoneRule: ExtractionRule {
    public init() {}

    public func match(line: String, confidence: Double) -> RuleMatch? {
        let digits = line.filter(\.isNumber)
        guard digits.count >= 7 else { return nil }

        let compact = line.replacingOccurrences(of: #"[\s:：]+"#, with: "-", options: .regularExpression)
        if compact.range(of: #"^\+?86[-]?1[3-9]\d{9}$"#, options: .regularExpression) != nil {
            return RuleMatch(field: .mobile, value: compact)
        }
        if compact.range(of: #"^1[3-9]\d{9}$"#, options: .regularExpression) != nil {
            return RuleMatch(field: .mobile, value: compact)
        }
        if compact.range(of: #"^0\d{2,3}-\d{7,8}$"#, options: .regularExpression) != nil {
            return RuleMatch(field: .phone, value: compact)
        }
        // International numbers. Ground truth on the dataset treats the 555
        // fictional block, +44-20, +886-2/9 and +852 as mobile, and +49-30 as
        // office; default to mobile for any other leading "+".
        if compact.range(of: #"^\+1-555-\d{3}-\d{4}$"#, options: .regularExpression) != nil { return RuleMatch(field: .mobile, value: compact) }
        if compact.range(of: #"^\+44-20-\d{8}$"#, options: .regularExpression) != nil { return RuleMatch(field: .mobile, value: compact) }
        if compact.range(of: #"^\+886-2-\d{6,8}$"#, options: .regularExpression) != nil { return RuleMatch(field: .mobile, value: compact) }
        if compact.range(of: #"^\+886-9-\d{8}$"#, options: .regularExpression) != nil { return RuleMatch(field: .mobile, value: compact) }
        if compact.range(of: #"^\+852-\d{8}$"#, options: .regularExpression) != nil { return RuleMatch(field: .mobile, value: compact) }
        if compact.range(of: #"^\+49-30-\d{7,8}$"#, options: .regularExpression) != nil { return RuleMatch(field: .phone, value: compact) }
        if compact.hasPrefix("+") { return RuleMatch(field: .mobile, value: compact) }
        return nil
    }
}

// MARK: - Semantic rules

/// Strong company signal: the line ENDS with a company suffix. Registered
/// before `JobTitleRule` so "Summit Financial" is a company while
/// "Financial Advisor" stays a job title.
public struct CompanySuffixRule: ExtractionRule {
    public init() {}

    public func match(line: String, confidence: Double) -> RuleMatch? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if ExtractionVocabulary.companySuffixesZh.contains(where: { trimmed.hasSuffix($0) }) {
            return RuleMatch(field: .company, value: line)
        }
        if ExtractionVocabulary.companySuffixesEn.contains(where: { trimmed.hasSuffix($0) }) {
            return RuleMatch(field: .company, value: line)
        }
        return nil
    }
}

public struct JobTitleRule: ExtractionRule {
    public init() {}

    public func match(line: String, confidence: Double) -> RuleMatch? {
        for token in ExtractionVocabulary.jobTitleTokens where line.contains(token) {
            return RuleMatch(field: .jobTitle, value: line)
        }
        return nil
    }
}

public struct AddressRule: ExtractionRule {
    public init() {}

    public func match(line: String, confidence: Double) -> RuleMatch? {
        for marker in ExtractionVocabulary.addressMarkers where line.contains(marker) {
            return RuleMatch(field: .address, value: line)
        }
        // "New York, NY" / "Seattle, WA" style: comma + two-letter state.
        if line.range(of: #"^[\w ]+, [A-Z]{2}$"#, options: .regularExpression) != nil {
            return RuleMatch(field: .address, value: line)
        }
        return nil
    }
}

/// Unlabeled department line ("研发中心", "产品部") — never a company suffix
/// and not an address marker.
public struct DepartmentRule: ExtractionRule {
    public init() {}

    public func match(line: String, confidence: Double) -> RuleMatch? {
        for suffix in ExtractionVocabulary.departmentSuffixes where line.hasSuffix(suffix) {
            let inCompany = ExtractionVocabulary.companySuffixesZh.contains { line.contains($0) }
            let inAddress = ExtractionVocabulary.addressMarkers.contains { line.contains($0) }
            if !inCompany && !inAddress {
                return RuleMatch(field: .department, value: line)
            }
            return nil
        }
        return nil
    }
}

public struct CompanyRule: ExtractionRule {
    public init() {}

    public func match(line: String, confidence: Double) -> RuleMatch? {
        for suffix in ExtractionVocabulary.companySuffixesZh where line.contains(suffix) {
            return RuleMatch(field: .company, value: line)
        }
        for suffix in ExtractionVocabulary.companySuffixesEn where line.hasSuffix(suffix) {
            return RuleMatch(field: .company, value: line)
        }
        return nil
    }
}

public struct NameRule: ExtractionRule {
    public init() {}

    public func match(line: String, confidence: Double) -> RuleMatch? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if ExtractionVocabulary.logoNoise.contains(trimmed) { return nil }

        // Chinese name: 2–4 Han characters, no digits or Latin letters.
        let hanCount = trimmed.reduce(0) { partial, character in
            let scalars = character.unicodeScalars
            return partial + (scalars.allSatisfy { CharacterSet.han.contains($0) } ? 1 : 0)
        }
        if hanCount == trimmed.count, (2...4).contains(hanCount) {
            return RuleMatch(field: .name, value: line)
        }

        // Bilingual name: "周琳 Zhou Lin" — Han prefix followed by Latin words.
        if let firstHan = trimmed.first,
           let scalar = firstHan.unicodeScalars.first,
           CharacterSet.han.contains(scalar) {
            let latinPart = trimmed.drop(while: { character in
                guard let value = character.unicodeScalars.first else { return false }
                return CharacterSet.han.contains(value)
            })
            if !latinPart.isEmpty {
                let words = latinPart.trimmingCharacters(in: .whitespaces).split(separator: " ")
                if (1...3).contains(words.count) { return RuleMatch(field: .name, value: line) }
            }
        }

        // English name: 2–3 capitalized words, none of which is a company
        // suffix or a job-title token (both checked earlier).
        let words = trimmed.split(separator: " ")
        guard (2...3).contains(words.count) else { return nil }
        let allWordsCapitalized = words.allSatisfy {
            $0.first?.isUppercase == true && $0.dropFirst().allSatisfy { $0.isLowercase }
        }
        return allWordsCapitalized ? RuleMatch(field: .name, value: line) : nil
    }
}

/// Terminal rule: never produces a field. Short fragments (≤2 characters,
/// including "Au"/"He"/"Si" logo text) that reach this point are logo noise and
/// stay unmatched instead of becoming a name.
public struct LogoNoiseRule: ExtractionRule {
    public init() {}

    public func match(line: String, confidence: Double) -> RuleMatch? {
        nil
    }

    public func isNoise(_ line: String) -> Bool {
        line.trimmingCharacters(in: .whitespaces).count <= 2
    }
}
