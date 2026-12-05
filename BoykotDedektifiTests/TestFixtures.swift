import Foundation
@testable import BoykotDedektifi

enum TestFixtures {
    static func brand(
        id: String,
        name: String,
        categoryID: String = "cat",
        categoryName: String = "Kategori",
        description: String = ""
    ) -> Brand {
        Brand(
            id: id,
            name: name,
            primaryCategoryID: categoryID,
            categoryIDs: [categoryID],
            description: description,
            status: "boycott",
            sourceURL: "https://www.boykot.co/d/\(id)",
            categoryNames: [categoryName]
        )
    }
}
