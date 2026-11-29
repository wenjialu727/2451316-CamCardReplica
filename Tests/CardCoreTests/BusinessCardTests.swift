import XCTest
@testable import CardCore

final class BusinessCardTests: XCTestCase {

    func testInitialStateUsesEmptyFields() {
        let card = BusinessCard()
        XCTAssertEqual(card.name, "")
        XCTAssertEqual(card.company, "")
        XCTAssertNil(card.originalImageFileName)
        XCTAssertTrue(card.tags.isEmpty)
    }

    func testDisplayNamePrefersNameOverCompany() {
        let card = TestSupport.card(name: "王建国", company: "华诚科技")
        XCTAssertEqual(card.displayName, "王建国")
    }

    func testDisplayNameFallsBackToCompany() {
        let card = TestSupport.card(name: "", company: "华诚科技")
        XCTAssertEqual(card.displayName, "华诚科技")
    }

    func testDisplayNameFallsBackToPlaceholder() {
        XCTAssertEqual(BusinessCard().displayName, "未命名名片")
    }

    func testSummaryLineJoinsJobTitleAndCompany() {
        let card = TestSupport.card(company: "华诚科技", jobTitle: "技术总监")
        XCTAssertEqual(card.summaryLine, "技术总监 · 华诚科技")
    }

    func testSummaryLineIsEmptyWhenNoMeta() {
        XCTAssertEqual(BusinessCard().summaryLine, "")
    }

    func testIsEmptyWhenAllFieldsMissing() {
        XCTAssertTrue(BusinessCard().isEmpty)
        XCTAssertFalse(TestSupport.card().isEmpty)
    }

    func testIsEmptyIgnoresWhitespaceOnlyFields() {
        var card = BusinessCard()
        card.name = "   "
        card.notes = "\n\t"
        XCTAssertTrue(card.isEmpty)
    }

    func testSearchableFieldsCoverSearchContract() {
        let card = TestSupport.card(
            name: "王建国", company: "华诚科技", jobTitle: "技术总监", department: "研发中心",
            mobile: "+86-138-0000-1234", mobile2: "+86-139-0000-9999",
            phone: "021-5555-0000", phone2: "021-5555-0002", fax: "021-5555-0001",
            email: "wang.jianguo@huacheng-tech.example.com",
            email2: "jianguo.wang@huacheng.example.com"
        )
        XCTAssertEqual(card.searchableFields, [
            "王建国", "华诚科技", "技术总监", "研发中心",
            "+86-138-0000-1234", "+86-139-0000-9999",
            "021-5555-0000", "021-5555-0002", "021-5555-0001",
            "wang.jianguo@huacheng-tech.example.com", "jianguo.wang@huacheng.example.com"
        ])
    }

    func testSecondPhoneSlotsParticipateInEmptyCheck() {
        var card = BusinessCard()
        card.mobile2 = "+86-139-0000-2222"
        XCTAssertFalse(card.isEmpty, "mobile2 alone is meaningful content")
        card.mobile2 = ""
        card.phone2 = "021-5555-0002"
        XCTAssertFalse(card.isEmpty, "phone2 alone is meaningful content")
    }

    func testLegacyJSONWithoutSecondPhoneSlotsStillDecodes() throws {
        let original = TestSupport.card(mobile: "+86-138-0000-1234")
        let encoded = try JSONEncoder().encode(original)
        var object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: encoded) as? [String: Any]
        )
        object.removeValue(forKey: "mobile2")
        object.removeValue(forKey: "phone2")
        let legacyData = try JSONSerialization.data(withJSONObject: object)

        let decoded = try JSONDecoder().decode(BusinessCard.self, from: legacyData)
        XCTAssertEqual(decoded.mobile2, "")
        XCTAssertEqual(decoded.phone2, "")
        XCTAssertEqual(decoded.mobile, original.mobile)
        XCTAssertEqual(decoded.id, original.id)
    }

    func testCodableRoundTripPreservesAllFields() throws {
        let original = TestSupport.card(
            name: "吴强", company: "上海芯联微电子", jobTitle: "总经理",
            mobile: "+86-138-0000-1111", phone: "021-5555-1111",
            email: "wuqiang@xinlian-micro.example.com",
            website: "www.xinlian-micro.example.com",
            address: "上海市张江高科技园区",
            tags: ["客户", "会议"], notes: "会议认识",
            createdAt: TestSupport.fixedDate
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(BusinessCard.self, from: data)
        XCTAssertEqual(decoded, original)
        XCTAssertEqual(decoded.id, original.id)
        XCTAssertEqual(decoded.createdAt, original.createdAt)
    }

    func testMissingFieldsStayEmptyThroughCodable() throws {
        let minimal = TestSupport.card(phone: "", website: "", address: "")
        let data = try JSONEncoder().encode(minimal)
        let decoded = try JSONDecoder().decode(BusinessCard.self, from: data)
        XCTAssertEqual(decoded.website, "")
        XCTAssertEqual(decoded.phone, "")
    }

    func testTagsAreUnique() {
        var card = TestSupport.card(tags: ["客户"])
        card.tags.insert("客户")
        XCTAssertEqual(card.tags.count, 1)
    }
}
