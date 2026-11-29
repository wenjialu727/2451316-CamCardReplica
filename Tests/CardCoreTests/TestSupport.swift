import Foundation
@testable import CardCore

/// Shared fixtures for tests.
enum TestSupport {
    static let fixedDate = Date(timeIntervalSince1970: 1_700_000_000)

    static func card(
        id: UUID = UUID(),
        name: String = "王建国",
        company: String = "华诚科技",
        jobTitle: String = "技术总监",
        department: String = "研发中心",
        mobile: String = "+86-138-0000-1234",
        mobile2: String = "",
        phone: String = "",
        phone2: String = "",
        fax: String = "",
        email: String = "wang.jianguo@huacheng-tech.example.com",
        email2: String = "",
        website: String = "www.huacheng-tech.example.com",
        address: String = "上海市浦东新区世纪大道1000号",
        tags: Set<String> = ["客户"],
        notes: String = "",
        createdAt: Date = TestSupport.fixedDate
    ) -> BusinessCard {
        BusinessCard(
            id: id,
            name: name,
            company: company,
            jobTitle: jobTitle,
            department: department,
            mobile: mobile,
            mobile2: mobile2,
            phone: phone,
            phone2: phone2,
            fax: fax,
            email: email,
            email2: email2,
            website: website,
            address: address,
            tags: tags,
            notes: notes,
            createdAt: createdAt
        )
    }
}
