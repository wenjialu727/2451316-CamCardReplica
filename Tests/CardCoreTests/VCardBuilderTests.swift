import XCTest
@testable import CardCore

final class VCardBuilderTests: XCTestCase {

    private func containsLine(_ vcf: String, prefix: String) -> Bool {
        vcf.components(separatedBy: "\r\n").contains { $0.hasPrefix(prefix) }
    }

    func testFullCardFieldMapping() {
        let card = TestSupport.card(
            name: "王建国", company: "华诚科技", jobTitle: "技术总监",
            mobile: "+86-138-0000-1234", phone: "021-5555-0000", fax: "021-5555-0001",
            email: "wang.jianguo@huacheng-tech.example.com",
            website: "www.huacheng-tech.example.com",
            address: "上海市浦东新区世纪大道1000号"
        )
        let vcf = VCardBuilder.vCard(card)

        XCTAssertTrue(vcf.contains("BEGIN:VCARD"))
        XCTAssertTrue(vcf.contains("VERSION:3.0"))
        XCTAssertTrue(vcf.contains("FN:王建国"))
        XCTAssertTrue(vcf.contains("N:王建国;;;;"))
        XCTAssertTrue(vcf.contains("ORG:华诚科技"))
        XCTAssertTrue(vcf.contains("TITLE:技术总监"))
        XCTAssertTrue(vcf.contains("TEL;TYPE=CELL:+86-138-0000-1234"))
        XCTAssertTrue(vcf.contains("TEL;TYPE=WORK:021-5555-0000"))
        XCTAssertTrue(vcf.contains("TEL;TYPE=FAX:021-5555-0001"))
        XCTAssertTrue(vcf.contains("EMAIL:wang.jianguo@huacheng-tech.example.com"))
        XCTAssertTrue(vcf.contains("ADR;TYPE=WORK:;;上海市浦东新区世纪大道1000号;;;;"))
        XCTAssertTrue(vcf.contains("END:VCARD"))
        // website is outside the T19 field-mapping contract and must not leak.
        XCTAssertFalse(vcf.contains("URL:"))
    }

    func testEmptyCardProducesMinimalVCard() {
        let vcf = VCardBuilder.vCard(BusinessCard())
        XCTAssertTrue(vcf.contains("BEGIN:VCARD"))
        XCTAssertTrue(vcf.contains("VERSION:3.0"))
        XCTAssertTrue(vcf.contains("FN:"))
        XCTAssertFalse(containsLine(vcf, prefix: "N:"))
        XCTAssertFalse(vcf.contains("ORG:"))
        XCTAssertFalse(vcf.contains("TEL;"))
        XCTAssertFalse(vcf.contains("EMAIL:"))
    }

    func testEscaping() {
        let card = TestSupport.card(name: "甲,乙;丙", company: "公司\\第一")
        let vcf = VCardBuilder.vCard(card)
        XCTAssertTrue(vcf.contains("FN:甲\\,乙\\;丙"))
        XCTAssertTrue(vcf.contains("ORG:公司\\\\第一"))
    }

    func testMultiCardExport() {
        let vcf = VCardBuilder.vCard([
            TestSupport.card(name: "甲"),
            TestSupport.card(name: "乙"),
        ])
        let beginCount = vcf.components(separatedBy: "BEGIN:VCARD").count - 1
        XCTAssertEqual(beginCount, 2)
        XCTAssertTrue(vcf.contains("END:VCARD"))
    }

    func testFullNameFallsBackToCompany() {
        let vcf = VCardBuilder.vCard(TestSupport.card(name: "", company: "华诚科技"))
        XCTAssertTrue(vcf.contains("FN:华诚科技"))
        XCTAssertFalse(containsLine(vcf, prefix: "N:"))
    }

    func testMultipleEmailsExported() {
        let card = TestSupport.card(email2: "second@example.com")
        let vcf = VCardBuilder.vCard(card)
        let emailLines = vcf.components(separatedBy: "\r\n").filter { $0.hasPrefix("EMAIL:") }
        XCTAssertEqual(emailLines, [
            "EMAIL:wang.jianguo@huacheng-tech.example.com",
            "EMAIL:second@example.com",
        ])
    }

    func testSecondMobileAndOfficePhoneExported() {
        let card = TestSupport.card(
            mobile: "+86-138-0000-1111", mobile2: "+86-139-0000-2222",
            phone: "021-5555-0000", phone2: "021-5555-0002"
        )
        let vcf = VCardBuilder.vCard(card)
        let cellLines = vcf.components(separatedBy: "\r\n").filter { $0.hasPrefix("TEL;TYPE=CELL:") }
        let workLines = vcf.components(separatedBy: "\r\n").filter { $0.hasPrefix("TEL;TYPE=WORK:") }
        XCTAssertEqual(cellLines, [
            "TEL;TYPE=CELL:+86-138-0000-1111",
            "TEL;TYPE=CELL:+86-139-0000-2222",
        ])
        XCTAssertEqual(workLines, [
            "TEL;TYPE=WORK:021-5555-0000",
            "TEL;TYPE=WORK:021-5555-0002",
        ])
    }

    func testOnlySecondSlotStillExported() {
        let card = TestSupport.card(mobile: "", mobile2: "+86-139-0000-2222", phone: "", phone2: "021-5555-0002")
        let vcf = VCardBuilder.vCard(card)
        XCTAssertTrue(vcf.contains("TEL;TYPE=CELL:+86-139-0000-2222"))
        XCTAssertTrue(vcf.contains("TEL;TYPE=WORK:021-5555-0002"))
    }
}
