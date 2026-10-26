import XCTest
@testable import CardCore

final class CardFieldValidationTests: XCTestCase {

    // MARK: - Email

    func testEmptyEmailIsValid() {
        XCTAssertTrue(CardFieldValidation.isValidEmail(""))
        XCTAssertTrue(CardFieldValidation.isValidEmail("   "))
    }

    func testValidEmails() {
        for value in ["a@b.co", "wang.jianguo@huacheng-tech.example.com", "user+tag@example.com"] {
            XCTAssertTrue(CardFieldValidation.isValidEmail(value), value)
        }
    }

    func testInvalidEmails() {
        for value in ["nouser", "a@b", "a b@c.com", "@c.com", "a@", "a@.com", "a@b..com"] {
            XCTAssertFalse(CardFieldValidation.isValidEmail(value), value)
        }
    }

    // MARK: - Phone

    func testEmptyPhoneIsValid() {
        XCTAssertTrue(CardFieldValidation.isValidPhone(""))
    }

    func testValidPhones() {
        for value in ["+86-138-0000-1234", "021-5550-1234", "(010) 6666-1111", "+1-555-010-1234", "027-8888-1234"] {
            XCTAssertTrue(CardFieldValidation.isValidPhone(value), value)
        }
    }

    func testInvalidPhones() {
        for value in ["abc", "+-", "12a34", "only-letters"] {
            XCTAssertFalse(CardFieldValidation.isValidPhone(value), value)
        }
    }

    // MARK: - Website

    func testEmptyWebsiteIsValid() {
        XCTAssertTrue(CardFieldValidation.isValidWebsite(""))
    }

    func testValidWebsites() {
        for value in ["www.example.com", "example.com", "https://example.com", "http://sub.example.org"] {
            XCTAssertTrue(CardFieldValidation.isValidWebsite(value), value)
        }
    }

    func testInvalidWebsites() {
        for value in ["no-dot", "has space.com", "example.c", "www..com"] {
            XCTAssertFalse(CardFieldValidation.isValidWebsite(value), value)
        }
    }
}
