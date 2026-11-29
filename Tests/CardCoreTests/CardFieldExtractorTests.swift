import Foundation
import XCTest
@testable import CardCore

/// W4 extraction layer tests: T08 structured extraction, T09 no-invention,
/// T10 multiple-phone split, dictionary correction, and a full regression
/// over the 40-card Ground Truth (extractor-only: perfect OCR lines must
/// reconstruct every GT field, isolating extractor errors from OCR errors).
final class CardFieldExtractorTests: XCTestCase {

    private let extractor = CardFieldExtractor()

    // MARK: - Helpers

    private func ocr(lines: [String], confidence: Double = 0.95) -> OcrResult {
        OcrResult(lines: lines.map {
            OcrResult.Line(text: $0, confidence: confidence,
                           normalizedRect: OcrResult.NormalizedRect(x: 0, y: 0, width: 1, height: 0.05))
        })
    }

    private func field(_ result: FieldExtractionResult, _ key: FieldKey) -> String {
        result.fields.first { $0.key == key }?.value ?? ""
    }

    // MARK: - T08: structured extraction

    func testT08_StructuredExtraction_ChineseCard() {
        // C01 shape: company + logo + name + job title + labeled fields.
        let result = extractor.extract(from: ocr(lines: [
            "华诚科技", "华诚", "王建国", "技术总监",
            "部门 研发中心", "手机 +86-138-0000-1234",
            "邮箱 wang.jianguo@huacheng-tech.example.com",
            "网址 www.huacheng-tech.example.com",
            "地址 上海市浦东新区世纪大道1000号",
        ]))

        XCTAssertEqual(field(result, .name), "王建国")
        XCTAssertEqual(field(result, .company), "华诚科技")
        XCTAssertEqual(field(result, .jobTitle), "技术总监")
        XCTAssertEqual(field(result, .department), "研发中心")
        XCTAssertEqual(field(result, .mobile), "+86-138-0000-1234")
        XCTAssertEqual(field(result, .email), "wang.jianguo@huacheng-tech.example.com")
        XCTAssertEqual(field(result, .website), "www.huacheng-tech.example.com")
        XCTAssertEqual(field(result, .address), "上海市浦东新区世纪大道1000号")
        // The logo fragment must not shadow the person name nor the company.
        XCTAssertEqual(field(result, .name), "王建国")
        XCTAssertTrue(result.unmatchedLines.contains("华诚"))
    }

    func testT08_StructuredExtraction_BilingualCard() {
        // C13 shape: bilingual name + job title kept whole.
        let result = extractor.extract(from: ocr(lines: [
            "上海芯联微电子", "吴强 （Wu Qiang）", "总经理 General Manager",
            "手机+86-138-0000-1111", "邮箱 wuqiang@xinlian-micro.example.com",
            "网址 www.xinlian-micro.example.com", "地址 上海市张江高科技园区",
        ]))
        XCTAssertEqual(field(result, .name), "吴强 （Wu Qiang）")
        XCTAssertEqual(field(result, .company), "上海芯联微电子")
        XCTAssertEqual(field(result, .jobTitle), "总经理 General Manager")
        XCTAssertEqual(field(result, .mobile), "+86-138-0000-1111")
        XCTAssertEqual(field(result, .address), "上海市张江高科技园区")
    }

    func testT08_StructuredExtraction_EnglishCard() {
        // C31 shape: English vertical card.
        let result = extractor.extract(from: ocr(lines: [
            "Vertex Robotics", "Catherine Lee", "Chief Operating Officer",
            "+1-555-010-9876", "catherine.lee@vertexrobotics.example.com",
            "www.vertexrobotics.example.com",
        ]))
        XCTAssertEqual(field(result, .name), "Catherine Lee")
        XCTAssertEqual(field(result, .company), "Vertex Robotics")
        XCTAssertEqual(field(result, .jobTitle), "Chief Operating Officer")
        XCTAssertEqual(field(result, .mobile), "+1-555-010-9876")
        XCTAssertEqual(field(result, .email), "catherine.lee@vertexrobotics.example.com")
        XCTAssertEqual(field(result, .website), "www.vertexrobotics.example.com")
    }

    func testT08_StructuredExtraction_OfficePhoneAndCity() {
        let result = extractor.extract(from: ocr(lines: [
            "致远咨询", "赵磊", "合伙人",
            "手机+86-135-0000-7890", "电话 020-8888-0000",
            "邮箱 zhaolei@zhiyuan-consulting.example.com",
            "地址 广州市天河区珠江新城华夏路30号",
        ]))
        XCTAssertEqual(field(result, .mobile), "+86-135-0000-7890")
        XCTAssertEqual(field(result, .phone), "020-8888-0000")
        XCTAssertEqual(field(result, .address), "广州市天河区珠江新城华夏路30号")
    }

    func testT08_NoLabelPhoneUsesNetworkShape() {
        // Unlabeled numbers are classified by shape (T10 semantics).
        let result = extractor.extract(from: ocr(lines: [
            "恒安物业", "郭涛", "项目经理", "手机 +86-135-0000-0001",
        ]))
        XCTAssertEqual(field(result, .mobile), "+86-135-0000-0001")
        XCTAssertEqual(field(result, .phone), "")
    }

    func testT08_MultipleEmailsExtractSeparately() {
        // Feature 4/6: a card with two email addresses must keep both.
        let result = extractor.extract(from: ocr(lines: [
            "天工机器人", "林悦", "商务经理",
            "邮箱 linyue@tiangong-robot.example.com",
            "邮箱 linyue.alt@tiangong-robot.example.com",
        ]))
        XCTAssertEqual(field(result, .email), "linyue@tiangong-robot.example.com")
        XCTAssertEqual(field(result, .email2), "linyue.alt@tiangong-robot.example.com")
    }

    // MARK: - T09: missing fields are never invented

    func testT09_MissingWebsiteStaysEmpty() {
        let result = extractor.extract(from: ocr(lines: [
            "晨光信息", "李芳", "高级产品经理", "部门 产品部",
            "电话 021-5550-1234", "邮箱 lifang@chenguang-info.example.com",
            "地址 北京市朝阳区望京SOHO T3",
        ]))
        XCTAssertEqual(field(result, .website), "")
        XCTAssertEqual(field(result, .fax), "")
        XCTAssertEqual(field(result, .notes), "")
    }

    func testT09_UnclassifiedLineGoesUnmatched() {
        let result = extractor.extract(from: ocr(lines: [
            "某公司", "张三", "总经理", "手机 +86-138-0000-0000",
            "这是一行无法归类的文本",
        ]))
        XCTAssertTrue(result.unmatchedLines.contains("这是一行无法归类的文本"))
        XCTAssertEqual(field(result, .address), "")
    }

    func testT09_EmptyOcrProducesEmptyCard() {
        let result = extractor.extract(from: ocr(lines: []))
        XCTAssertTrue(result.card.isEmpty)
        XCTAssertTrue(result.fields.isEmpty)
    }

    // MARK: - T10: multiple phones are split, not overwritten

    func testT10_MultiplePhonesSplit() {
        // C21 shape: mobile + office + fax on one card.
        let result = extractor.extract(from: ocr(lines: [
            "华中精密制造", "徐强", "销售总监",
            "手机 +86-138-0000-6666", "电话 027-8888-1234", "传真 027-8888-1235",
            "邮箱 xuqiang@huazhong-precision.example.com", "地址 武汉市东湖高新区",
        ]))
        XCTAssertEqual(field(result, .mobile), "+86-138-0000-6666")
        XCTAssertEqual(field(result, .phone), "027-8888-1234")
        XCTAssertEqual(field(result, .fax), "027-8888-1235")
    }

    func testT10_LabelWithoutSeparator() {
        let result = extractor.extract(from: ocr(lines: [
            "天工机器人", "林悦", "商务经理",
            "手机+86-139-0000-7777", "邮箱 linyue@tiangong-robot.example.com",
            "网址 www.tiangong-robot.example.com",
        ]))
        XCTAssertEqual(field(result, .mobile), "+86-139-0000-7777")
    }

    // MARK: - Second phone slots (peer review A2)

    private func ocr(entries: [(text: String, confidence: Double)]) -> OcrResult {
        OcrResult(lines: entries.map {
            OcrResult.Line(text: $0.text, confidence: $0.confidence,
                           normalizedRect: OcrResult.NormalizedRect(x: 0, y: 0, width: 1, height: 0.05))
        })
    }

    func testT10_SecondMobileFillsMobile2AndThirdIsDropped() {
        let result = extractor.extract(from: ocr(lines: [
            "华诚科技", "王建国", "技术总监",
            "手机 +86-138-0000-1111", "手机 +86-139-0000-2222", "手机 +86-137-0000-3333",
        ]))
        XCTAssertEqual(field(result, .mobile), "+86-138-0000-1111")
        XCTAssertEqual(field(result, .mobile2), "+86-139-0000-2222")
        XCTAssertEqual(result.card.mobile, "+86-138-0000-1111")
        XCTAssertEqual(result.card.mobile2, "+86-139-0000-2222")
        XCTAssertNotEqual(field(result, .mobile2), "+86-137-0000-3333", "third number has no slot")
    }

    func testT10_SecondOfficePhoneFillsPhone2() {
        let result = extractor.extract(from: ocr(lines: [
            "华中精密制造", "徐强", "销售总监",
            "电话 027-8888-1234", "电话 027-8888-5678",
        ]))
        XCTAssertEqual(field(result, .phone), "027-8888-1234")
        XCTAssertEqual(field(result, .phone2), "027-8888-5678")
    }

    func testT10_SecondMobileKeepsProvenance() {
        let result = extractor.extract(from: ocr(lines: [
            "华诚科技", "王建国", "手机 +86-138-0000-1111", "手机 +86-139-0000-2222",
        ]))
        let second = result.fields.first { $0.key == .mobile2 }
        XCTAssertEqual(second?.sourceLine, "手机 +86-139-0000-2222")
    }

    // MARK: - Company vs job title (peer review R04)

    func testR04_CompanySuffixBeatsJobTitleVocabulary() {
        let result = extractor.extract(from: ocr(lines: [
            "Summit Financial", "Daniel Miller", "Financial Advisor", "+1-555-010-6789",
        ]))
        XCTAssertEqual(field(result, .company), "Summit Financial")
        XCTAssertEqual(field(result, .jobTitle), "Financial Advisor")
        XCTAssertEqual(field(result, .name), "Daniel Miller")
    }

    func testR04_DesignDirectorStaysJobTitle() {
        // "设计" is also a Chinese company suffix, but the line ENDS with 总监.
        let result = extractor.extract(from: ocr(lines: ["华美装饰", "顾晓芸", "设计总监"]))
        XCTAssertEqual(field(result, .jobTitle), "设计总监")
        XCTAssertEqual(field(result, .company), "华美装饰")
    }

    func testR04_CompanyStillWinsOverNameShape() {
        let result = extractor.extract(from: ocr(lines: ["Summit Financial", "Aurora Labs"]))
        XCTAssertEqual(field(result, .company), "Summit Financial")
    }

    // MARK: - Review threshold (peer review B5)

    func testB5_FieldAtPointSixIsNotFlagged() {
        let result = extractor.extract(from: ocr(entries: [
            (text: "华诚科技", confidence: 0.6),
            (text: "王建国", confidence: 0.6),
        ]))
        XCTAssertFalse(result.fields.isEmpty)
        XCTAssertTrue(result.needsReview.isEmpty, "0.6 is above the 0.5 threshold")
    }

    func testB5_FieldBelowHalfIsFlagged() {
        let result = extractor.extract(from: ocr(entries: [
            (text: "华诚科技", confidence: 0.4),
            (text: "王建国", confidence: 0.4),
        ]))
        XCTAssertEqual(Set(result.needsReview.map(\.key)), [.company, .name])
    }

    func testB5_CorrectedFieldStaysFlaggedAtHighConfidence() {
        let result = extractor.extract(from: ocr(entries: [
            (text: "技术总脂", confidence: 0.95),
        ]))
        XCTAssertEqual(field(result, .jobTitle), "技术总监")
        XCTAssertEqual(result.needsReview.map(\.key), [.jobTitle])
    }

    // MARK: - Dictionary correction (W3 observed errors)

    func testDictionaryCorrection_JobTitle() {
        let result = extractor.extract(from: ocr(lines: [
            "华诚科技", "王建国", "技术总脂", "部门 研发中心",
            "手机 +86-138-0000-1234",
            "邮箱 wang.jianguo@huacheng-tech.example.com",
            "网址 www.huacheng-tech.example.com",
            "地址 上海市浦东新区世纪大首1000号",
        ]))
        XCTAssertEqual(field(result, .jobTitle), "技术总监")
        XCTAssertEqual(field(result, .address), "上海市浦东新区世纪大道1000号")
        let corrected = result.fields.filter(\.needsReview)
        XCTAssertEqual(Set(corrected.map(\.key)), [.jobTitle, .address])
    }

    func testDictionaryCorrection_EnglishNameAndCompany() {
        let result = extractor.extract(from: ocr(lines: [
            "Bluepeak Systems", "Saran Jonnson", "VP Engineering",
            "口口+1-555-010-2345", "口口 sarah.j@bluepeak.example.com",
            "口口 Seattle, WA",
        ]))
        XCTAssertEqual(field(result, .name), "Sarah Johnson")
        XCTAssertEqual(field(result, .mobile), "+1-555-010-2345")
        XCTAssertEqual(field(result, .address), "Seattle, WA")
    }

    func testDictionaryCorrection_NoisePrefixStripped() {
        let result = extractor.extract(from: ocr(lines: [
            "Aurora Labs", "David Chen", "Technical Director",
            "口口+1-555-010-1234", "口口 david.chen@auroralabs.example.com",
            "ao www.auroralabs.example.com",
        ]))
        XCTAssertEqual(field(result, .mobile), "+1-555-010-1234")
        XCTAssertEqual(field(result, .email), "david.chen@auroralabs.example.com")
        XCTAssertEqual(field(result, .website), "www.auroralabs.example.com")
    }

    func testDictionaryCorrection_EmailWhitespaceAroundAt() {
        let result = extractor.extract(from: ocr(lines: [
            "瑞安保险", "吴敏", "客户经理",
            "手机 +86-139-0000-2938", "邮箱 wumin @ruian-insurance.example.com",
            "地址 南京市建邺区",
        ]))
        XCTAssertEqual(field(result, .email), "wumin@ruian-insurance.example.com")
    }

    // MARK: - Merge determinism

    func testMerge_FirstCompanyWins_LogoIgnored() {
        let result = extractor.extract(from: ocr(lines: [
            "蓝海资本", "张伟", "投资总监",
            "手机 +86-139-0000-5678", "邮箱 zhang.wei@blueocean-capital.example.com",
            "网址 www.blueocean-capital.example.com", "蓝海",
        ]))
        XCTAssertEqual(field(result, .company), "蓝海资本")
        XCTAssertEqual(field(result, .name), "张伟")
        XCTAssertTrue(result.unmatchedLines.contains("蓝海"))
    }

    // MARK: - 40-card Ground Truth regression (extractor-only)

    func testDataset_GroundTruthReconstructsAllFields() throws {
        let gtData = try loadGroundTruth()
        var totalExpected = 0
        var totalHit = 0
        var misses: [String] = []

        for card in gtData.cards {
            // Perfect OCR: one labeled line per GT field (labels exercise the
            // same code path the real pipeline uses for the 40 cards).
            let lines = card.ground_truth.map { key, value -> String in
                guard let label = Self.label(for: key) else { return value }
                return value.isEmpty ? value : "\(label) \(value)"
            }
            .filter { !$0.isEmpty }

            let result = extractor.extract(from: ocr(lines: lines))
            for (key, expected) in card.ground_truth where !expected.isEmpty {
                totalExpected += 1
                if let fieldKey = FieldKey(rawValue: key), field(result, fieldKey) == expected {
                    totalHit += 1
                } else {
                    misses.append("\(card.id).\(key): expected \(expected), got \(field(result, FieldKey(rawValue: key) ?? .notes))")
                }
            }
        }

        XCTAssertEqual(totalExpected, totalHit, "misses: \(misses.joined(separator: " | "))")
    }

    // MARK: - Ground truth loading

    private struct GroundTruthFile: Decodable {
        let dataset_version: String
        let count: Int
        let cards: [GroundTruthCard]
    }

    private struct GroundTruthCard: Decodable {
        let id: String
        let category: String
        let layout: String
        let ground_truth: [String: String]
    }

    private func loadGroundTruth() throws -> GroundTruthFile {
        let root = FileManager.default.currentDirectoryPath
        let path = (root as NSString).appendingPathComponent("dataset/ground_truth.json")
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        return try JSONDecoder().decode(GroundTruthFile.self, from: data)
    }

    private static func label(for key: String) -> String? {
        switch key {
        case "name": return "姓名"
        case "company": return "公司"
        case "jobTitle": return "职位"
        case "department": return "部门"
        case "mobile": return "手机"
        case "phone": return "电话"
        case "fax": return "传真"
        case "email": return "邮箱"
        case "email2": return "邮箱2"
        case "website": return "网址"
        case "address": return "地址"
        case "notes": return "备注"
        default: return nil
        }
    }
}
