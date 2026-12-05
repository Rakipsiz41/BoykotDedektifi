import XCTest
@testable import BoykotDedektifi

final class BarcodeMatcherTests: XCTestCase {
    private let brands = [
        TestFixtures.brand(id: "ulker", name: "Ülker"),
        TestFixtures.brand(id: "coca-cola", name: "Coca Cola"),
        TestFixtures.brand(id: "pinar", name: "Pınar"),
        TestFixtures.brand(id: "ar", name: "Ar")
    ]

    func testSingleWordBrandMatchesProductBrand() {
        let matches = BarcodeMatcher.matches(
            brandNames: ["ULKER"],
            productName: "Ülker Çikolata",
            brands: brands
        )
        XCTAssertEqual(matches.map(\.id), ["ulker"])
    }

    func testMultiWordBrandMatchesHyphenatedCandidate() {
        let matches = BarcodeMatcher.matches(
            brandNames: ["Coca-Cola Zero Sugar"],
            productName: "Coca-Cola Zero",
            brands: brands
        )
        XCTAssertEqual(matches.map(\.id), ["coca-cola"])
    }

    func testProductNameIsUsedWhenBrandNamesAreEmpty() {
        let matches = BarcodeMatcher.matches(
            brandNames: [],
            productName: "Pınar Süt",
            brands: brands
        )
        XCTAssertEqual(matches.map(\.id), ["pinar"])
    }

    func testShortBrandDoesNotMatchUnrelatedLongerWord() {
        let matches = BarcodeMatcher.matches(
            brandNames: ["Arçelik"],
            productName: "Arçelik Buzdolabı",
            brands: brands
        )
        XCTAssertFalse(matches.contains { $0.id == "ar" })
    }

    func testLongSingleTokenAllowsPrefixMatch() {
        let matches = BarcodeMatcher.matches(
            brandNames: ["Ulkerli"],
            productName: "Ulkerli Gofret",
            brands: brands
        )
        XCTAssertTrue(matches.contains { $0.id == "ulker" })
    }

    func testUnrelatedProductReturnsNoMatches() {
        let matches = BarcodeMatcher.matches(
            brandNames: ["Nestle"],
            productName: "Nestle Su",
            brands: brands
        )
        XCTAssertTrue(matches.isEmpty)
    }
}
