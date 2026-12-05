import XCTest
@testable import BoykotDedektifi

final class BrandIndexTests: XCTestCase {
    private var index: BrandIndex!

    override func setUp() {
        super.setUp()
        index = BrandIndex(dataset: makeDataset())
    }

    func testTurkishAndPunctuationInsensitiveSearch() {
        XCTAssertEqual(index.search(query: "coca cola", categoryID: nil).first?.name, "Coca-Cola")
        XCTAssertEqual(index.search(query: "cocacola", categoryID: nil).first?.name, "Coca-Cola")
        XCTAssertEqual(index.search(query: "ulker", categoryID: nil).first?.name, "Ülker")
        XCTAssertEqual(index.search(query: "şok", categoryID: nil).first?.name, "Şok Market")
        XCTAssertEqual(index.search(query: "mcdonalds", categoryID: nil).first?.name, "McDonald's")
    }

    func testCategoryFilter() {
        let results = index.search(query: "", categoryID: "gida")
        XCTAssertEqual(Set(results.map(\.name)), Set(["McDonald's", "Şok Market", "Ülker"]))
        XCTAssertEqual(index.brandCount(in: "gida"), 3)
    }

    func testUnknownCategoryReturnsNoResults() {
        XCTAssertTrue(index.search(query: "", categoryID: "bilinmeyen").isEmpty)
        XCTAssertEqual(index.brandCount(in: "bilinmeyen"), 0)
    }

    func testCategoryNamesResolveFromIDs() {
        let brand = index.search(query: "coca", categoryID: nil).first!
        XCTAssertEqual(index.categoryNames(for: brand), ["İçecek"])
    }

    func testSearchMatchesCategoryNames() {
        let results = index.search(query: "icecek", categoryID: nil)
        XCTAssertEqual(results.map(\.name), ["Coca-Cola"])
    }

    func testSearchRequiresEveryToken() {
        XCTAssertTrue(index.search(query: "coca zero", categoryID: nil).isEmpty)
    }

    func testAllBrandsSearchContainsEveryBrand() {
        let names = index.search(query: "", categoryID: nil).map(\.name)
        XCTAssertEqual(Set(names), Set(["Coca-Cola", "McDonald's", "Şok Market", "Ülker"]))
    }

    private func makeDataset() -> BoycottDataset {
        let categories = [
            BoycottCategory(id: "icecek", name: "İçecek", sourceURL: nil, brandCount: 1),
            BoycottCategory(id: "gida", name: "Gıda", sourceURL: nil, brandCount: 3)
        ]
        let brands = [
            Brand(
                id: "coca-cola",
                name: "Coca-Cola",
                primaryCategoryID: "icecek",
                categoryIDs: ["icecek"],
                description: "Gazlı içecek.",
                status: "boycott",
                sourceURL: nil,
                categoryNames: ["İçecek"]
            ),
            Brand(
                id: "ulker",
                name: "Ülker",
                primaryCategoryID: "gida",
                categoryIDs: ["gida"],
                description: "Bisküvi ve çikolata.",
                status: "boycott",
                sourceURL: nil,
                categoryNames: ["Gıda"]
            ),
            Brand(
                id: "sok-market",
                name: "Şok Market",
                primaryCategoryID: "gida",
                categoryIDs: ["gida"],
                description: "Market zinciri.",
                status: "boycott",
                sourceURL: nil,
                categoryNames: ["Gıda"]
            ),
            Brand(
                id: "mcdonalds",
                name: "McDonald's",
                primaryCategoryID: "gida",
                categoryIDs: ["gida"],
                description: "Fast food.",
                status: "boycott",
                sourceURL: nil,
                categoryNames: ["Gıda"]
            )
        ]
        return BoycottDataset(
            schemaVersion: 1,
            datasetVersion: "test",
            contentHash: nil,
            generatedAt: "",
            source: .empty,
            categories: categories,
            brands: brands
        )
    }
}
