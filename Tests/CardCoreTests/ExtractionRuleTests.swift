import XCTest
@testable import CardCore

final class ExtractionRuleTests: XCTestCase {
    private let confidence = 0.9

    func testLabelRuleStripsPrefixAndSeparator() {
        let match = LabelRule().match(line: "手机：+86-138-0000-1234", confidence: confidence)
        XCTAssertEqual(match?.field, .mobile)
        XCTAssertEqual(match?.value, "+86-138-0000-1234")
    }

    func testLabelRuleWithEmptyValueStaysEmptyMatch() {
        let match = LabelRule().match(line: "电话：", confidence: confidence)
        XCTAssertEqual(match?.field, .phone)
        XCTAssertEqual(match?.value, "")
    }

    func testEmailRule() {
        let match = EmailRule().match(line: "联系 wang.jianguo@huacheng-tech.example.com", confidence: confidence)
        XCTAssertEqual(match?.field, .email)
        XCTAssertEqual(match?.value, "wang.jianguo@huacheng-tech.example.com")
        XCTAssertNil(EmailRule().match(line: "无邮箱", confidence: confidence))
    }

    func testWebsiteRule() {
        XCTAssertEqual(WebsiteRule().match(line: "www.example.com", confidence: confidence)?.field, .website)
        XCTAssertEqual(WebsiteRule().match(line: "https://example.com/card", confidence: confidence)?.field, .website)
        XCTAssertNil(WebsiteRule().match(line: "普通文字", confidence: confidence))
    }

    func testPhoneRuleSplitsMobileAndOfficeShapes() {
        XCTAssertEqual(PhoneRule().match(line: "13800001234", confidence: confidence)?.field, .mobile)
        XCTAssertEqual(PhoneRule().match(line: "027-8888-1234", confidence: confidence)?.field, .phone)
        XCTAssertNil(PhoneRule().match(line: "12345", confidence: confidence))
    }

    func testCompanySuffixRuleBeatsJobTitleVocabulary() {
        // "Summit Financial" ends with a company suffix → company.
        XCTAssertEqual(CompanySuffixRule().match(line: "Summit Financial", confidence: confidence)?.field, .company)
        // "Financial Advisor" has no company suffix → job title rule wins.
        XCTAssertEqual(JobTitleRule().match(line: "Financial Advisor", confidence: confidence)?.field, .jobTitle)
    }

    func testDepartmentRuleRejectsCompanyAndAddressLines() {
        XCTAssertEqual(DepartmentRule().match(line: "研发中心", confidence: confidence)?.field, .department)
        // Contains a company suffix ("科技") → not a department.
        XCTAssertNil(DepartmentRule().match(line: "华诚科技中心", confidence: confidence))
        // Contains an address marker ("路") → not a department.
        XCTAssertNil(DepartmentRule().match(line: "中山路部", confidence: confidence))
    }

    func testNameRule() {
        XCTAssertEqual(NameRule().match(line: "王建国", confidence: confidence)?.field, .name)
        XCTAssertEqual(NameRule().match(line: "Sarah Johnson", confidence: confidence)?.field, .name)
        // Logo noise is excluded so it never shadows the real name.
        XCTAssertNil(NameRule().match(line: "华诚", confidence: confidence))
    }

    func testLogoNoiseRuleNeverProducesAField() {
        XCTAssertNil(LogoNoiseRule().match(line: "Au", confidence: confidence))
        XCTAssertTrue(LogoNoiseRule().isNoise("Au"))
        XCTAssertFalse(LogoNoiseRule().isNoise("王建国"))
    }

    func testRuleOrderPutsLabelAndShapeRulesBeforeSemantics() throws {
        let order = CardFieldExtractor().ruleOrder

        XCTAssertEqual(order.first, "LabelRule")
        let label = try XCTUnwrap(order.firstIndex(of: "LabelRule"))
        let email = try XCTUnwrap(order.firstIndex(of: "EmailRule"))
        let phone = try XCTUnwrap(order.firstIndex(of: "PhoneRule"))
        let companySuffix = try XCTUnwrap(order.firstIndex(of: "CompanySuffixRule"))
        let jobTitle = try XCTUnwrap(order.firstIndex(of: "JobTitleRule"))
        let name = try XCTUnwrap(order.firstIndex(of: "NameRule"))

        XCTAssertLessThan(label, email)
        XCTAssertLessThan(email, phone)
        XCTAssertLessThan(phone, companySuffix)
        XCTAssertLessThan(companySuffix, jobTitle)
        XCTAssertLessThan(jobTitle, name)
    }

    func testFirstHitWinsForMixedLine() {
        // A labeled line never falls through to the shape rules.
        let result = CardFieldExtractor().extract(from: OcrResult(lines: [
            OcrResult.Line(text: "邮箱 13800001234@example.com", confidence: 0.9,
                           normalizedRect: OcrResult.NormalizedRect(x: 0, y: 0, width: 1, height: 0.1)),
        ]))
        XCTAssertEqual(result.card.email, "13800001234@example.com")
        XCTAssertEqual(result.card.mobile, "")
    }
}
