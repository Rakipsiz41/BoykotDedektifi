import XCTest
@testable import BoykotDedektifi

final class DatasetDecodingTests: XCTestCase {
    func testBundledSeedDecodesAndValidates() throws {
        let dataset = try TestData.loadBundledSeed()
        XCTAssertGreaterThanOrEqual(dataset.brands.count, AppConfig.minimumValidBrandCount)
        XCTAssertGreaterThan(dataset.categories.count, 5)
        XCTAssertNoThrow(try dataset.validate())
        XCTAssertFalse(dataset.datasetVersion.isEmpty)
        XCTAssertNotNil(dataset.generatedDate)
    }

    func testBundledSeedIsIncludedInAppBundle() {
        let bundle = Bundle(for: DatasetStore.self)
        XCTAssertNotNil(
            bundle.url(forResource: "brands", withExtension: "json"),
            "brands.json uygulama paketine eklenmemiş."
        )
    }

    func testMinimalPayloadUsesDefaults() throws {
        let json = """
        {
          "categories": [{"id": "c1", "name": "Kategori"}],
          "brands": [{"id": "b1", "name": "Marka"}]
        }
        """
        let dataset = try JSONDecoder().decode(BoycottDataset.self, from: Data(json.utf8))
        XCTAssertEqual(dataset.schemaVersion, 1)
        XCTAssertEqual(dataset.source.name, "boykot.co")
        XCTAssertEqual(dataset.brands.count, 1)
        XCTAssertEqual(dataset.brands[0].status, "boycott")
        XCTAssertTrue(dataset.brands[0].isBoycott)
        XCTAssertEqual(dataset.brands[0].primaryCategoryID, "")
        XCTAssertTrue(dataset.brands[0].categoryIDs.isEmpty)
        XCTAssertThrowsError(try dataset.validate())
    }

    func testValidDatasetPassesValidation() {
        XCTAssertNoThrow(try TestData.makeValidDataset().validate())
    }

    func testUnsupportedSchemaFailsValidation() throws {
        let dataset = TestData.makeValidDataset(schemaVersion: 99)
        XCTAssertThrowsError(try dataset.validate()) { error in
            guard case DatasetError.unsupportedSchema(99) = error else {
                return XCTFail("Beklenmeyen hata: \(error)")
            }
        }
    }

    func testEmptyBrandsFailsValidation() {
        let dataset = TestData.makeDataset(brands: [])
        XCTAssertThrowsError(try dataset.validate())
    }

    func testTooFewBrandsFailsValidation() {
        let dataset = TestData.makeValidDataset(brandCount: 5)
        XCTAssertThrowsError(try dataset.validate())
    }

    func testDuplicateBrandIDsFailValidation() {
        let brand = TestFixtures.brand(id: "same", name: "Aynı")
        let dataset = TestData.makeDataset(brands: Array(repeating: brand, count: 100))
        XCTAssertThrowsError(try dataset.validate())
    }

    func testUnknownCategoryFailsValidation() {
        var brands = TestData.makeBrands(count: 99)
        brands.append(TestFixtures.brand(id: "bad", name: "Kötü", categoryID: "missing"))
        let dataset = TestData.makeDataset(brands: brands)
        XCTAssertThrowsError(try dataset.validate())
    }

    func testDuplicateCategoryIDsFailValidation() {
        let categories = [TestData.category, TestData.category]
        let dataset = TestData.makeDataset(
            brands: TestData.makeBrands(count: 100),
            categories: categories
        )
        XCTAssertThrowsError(try dataset.validate())
    }

    func testCacheMetadataRoundTrip() throws {
        let metadata = CacheMetadata(
            lastChecked: Date(timeIntervalSince1970: 1_700_000_000),
            lastUpdated: Date(timeIntervalSince1970: 1_700_000_100),
            etag: "\"abc\"",
            contentHash: "hash",
            byteCount: 1234,
            source: .downloaded
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(metadata)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        XCTAssertEqual(try decoder.decode(CacheMetadata.self, from: data), metadata)
    }

    func testCacheMetadataMissingKeysUseDefaults() throws {
        let metadata = try JSONDecoder().decode(CacheMetadata.self, from: Data("{}".utf8))
        XCTAssertNil(metadata.lastChecked)
        XCTAssertNil(metadata.lastUpdated)
        XCTAssertNil(metadata.etag)
        XCTAssertNil(metadata.contentHash)
        XCTAssertEqual(metadata.byteCount, 0)
        XCTAssertEqual(metadata.source, .bundled)
    }
}

enum TestData {
    static let category = BoycottCategory(
        id: "cat",
        name: "Kategori",
        sourceURL: "https://www.boykot.co/c/cat",
        brandCount: 100
    )

    static func loadBundledSeed() throws -> BoycottDataset {
        let bundle = Bundle(for: DatasetStore.self)
        let url = bundle.url(forResource: "brands", withExtension: "json")
            ?? repositorySeedURL
        guard let url else {
            throw NSError(domain: "TestData", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "brands.json test paketinde veya depoda bulunamadı."
            ])
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(BoycottDataset.self, from: data)
    }

    static func makeBrands(count: Int = 100) -> [Brand] {
        (0..<count).map { index in
            TestFixtures.brand(id: "brand-\(index)", name: "Marka \(index)")
        }
    }

    static func makeDataset(
        brands: [Brand],
        categories: [BoycottCategory] = [category],
        schemaVersion: Int = AppConfig.supportedSchemaVersion
    ) -> BoycottDataset {
        BoycottDataset(
            schemaVersion: schemaVersion,
            datasetVersion: "test",
            contentHash: "test-hash",
            generatedAt: "2026-12-04T14:28:07Z",
            source: .empty,
            categories: categories,
            brands: brands
        )
    }

    static func makeValidDataset(
        brandCount: Int = 100,
        schemaVersion: Int = AppConfig.supportedSchemaVersion
    ) -> BoycottDataset {
        makeDataset(
            brands: makeBrands(count: brandCount),
            schemaVersion: schemaVersion
        )
    }

    private static var repositorySeedURL: URL? {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let url = root
            .appendingPathComponent("BoykotDedektifi")
            .appendingPathComponent("Resources")
            .appendingPathComponent("brands.json")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }
}
