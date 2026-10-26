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
        mobile: String = "+86-138-0000-1234",
        phone: String = "",
        email: String = "wang.jianguo@huacheng-tech.example.com",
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
            mobile: mobile,
            phone: phone,
            email: email,
            website: website,
            address: address,
            tags: tags,
            notes: notes,
            createdAt: createdAt
        )
    }
}
