import Foundation

/// Preview and test fixtures. All data is fictional.
public enum MockCardFactory {

    public static func makeCard(
        name: String = "",
        company: String = "",
        jobTitle: String = "",
        department: String = "",
        mobile: String = "",
        phone: String = "",
        fax: String = "",
        email: String = "",
        email2: String = "",
        website: String = "",
        address: String = "",
        tags: Set<String> = [],
        notes: String = "",
        createdAt: Date = Date()
    ) -> BusinessCard {
        BusinessCard(
            name: name,
            company: company,
            jobTitle: jobTitle,
            department: department,
            mobile: mobile,
            phone: phone,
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

    /// Three representative cards used by SwiftUI previews and UI test seeding.
    public static func previewCards() -> [BusinessCard] {
        [
            makeCard(
                name: "王建国",
                company: "华诚科技",
                jobTitle: "技术总监",
                mobile: "+86-138-0000-1234",
                email: "wang.jianguo@huacheng-tech.example.com",
                email2: "jianguo.wang@huacheng.example.com",
                website: "www.huacheng-tech.example.com",
                address: "上海市浦东新区世纪大道1000号",
                tags: ["客户", "会议"],
                notes: "2026 移动计算会议认识"
            ),
            makeCard(
                name: "Sarah Johnson",
                company: "Bluepeak Systems",
                jobTitle: "VP Engineering",
                mobile: "+1-555-010-2345",
                email: "sarah.j@bluepeak.example.com",
                address: "Seattle, WA",
                tags: ["合作伙伴"]
            ),
            makeCard(
                name: "罗敏",
                company: "清源环境",
                jobTitle: "运营总监",
                mobile: "+86-136-0000-9999",
                email: "luomin@qingyuan-env.example.com"
            )
        ]
    }
}
