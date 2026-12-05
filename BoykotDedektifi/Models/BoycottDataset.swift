import Foundation

struct BoycottDataset: Codable, Equatable, Sendable {
    let schemaVersion: Int
    let datasetVersion: String
    let contentHash: String?
    let generatedAt: String
    let source: DatasetSource
    let categories: [BoycottCategory]
    let brands: [Brand]

    init(
        schemaVersion: Int,
        datasetVersion: String,
        contentHash: String?,
        generatedAt: String,
        source: DatasetSource,
        categories: [BoycottCategory],
        brands: [Brand]
    ) {
        self.schemaVersion = schemaVersion
        self.datasetVersion = datasetVersion
        self.contentHash = contentHash
        self.generatedAt = generatedAt
        self.source = source
        self.categories = categories
        self.brands = brands
    }

    static let empty = BoycottDataset(
        schemaVersion: AppConfig.supportedSchemaVersion,
        datasetVersion: "boş",
        contentHash: nil,
        generatedAt: "",
        source: .empty,
        categories: [],
        brands: []
    )

    var generatedDate: Date? {
        ISO8601DateParser.date(from: generatedAt)
    }

    var validBrands: [Brand] {
        brands.filter { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    func validate() throws {
        guard schemaVersion >= 1 else {
            throw DatasetError.invalidPayload("Veri şeması sürümü geçersiz.")
        }
        guard schemaVersion <= AppConfig.supportedSchemaVersion else {
            throw DatasetError.unsupportedSchema(schemaVersion)
        }
        guard !categories.isEmpty else {
            throw DatasetError.invalidPayload("Kategori listesi boş.")
        }

        let categoryIDs = Set(categories.map(\.id))
        guard !categoryIDs.contains(""), categoryIDs.count == categories.count else {
            throw DatasetError.invalidPayload("Kategori kimlikleri eksik veya yineleniyor.")
        }

        guard !validBrands.isEmpty else {
            throw DatasetError.invalidPayload("Marka listesi boş.")
        }
        guard validBrands.count >= AppConfig.minimumValidBrandCount else {
            throw DatasetError.invalidPayload("Marka listesi beklenenden küçük (\(validBrands.count) marka).")
        }

        let brandIDs = brands.map(\.id)
        guard !brandIDs.contains(""), Set(brandIDs).count == brandIDs.count else {
            throw DatasetError.invalidPayload("Marka kimlikleri eksik veya yineleniyor.")
        }

        for brand in brands {
            let ids = brand.categoryIDs.isEmpty
                ? (brand.primaryCategoryID.isEmpty ? [] : [brand.primaryCategoryID])
                : brand.categoryIDs
            guard !brand.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  !ids.isEmpty,
                  ids.allSatisfy(categoryIDs.contains) else {
                throw DatasetError.invalidPayload("Geçersiz marka kaydı: \(brand.name).")
            }
        }
    }

    private enum CodingKeys: String, CodingKey {
        case schemaVersion, datasetVersion, contentHash, generatedAt, source, categories, brands
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try container.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        datasetVersion = try container.decodeIfPresent(String.self, forKey: .datasetVersion) ?? "bilinmiyor"
        contentHash = try container.decodeIfPresent(String.self, forKey: .contentHash)
        generatedAt = try container.decodeIfPresent(String.self, forKey: .generatedAt) ?? ""
        source = try container.decodeIfPresent(DatasetSource.self, forKey: .source) ?? .empty
        categories = try container.decodeIfPresent([BoycottCategory].self, forKey: .categories) ?? []
        brands = try container.decodeIfPresent([Brand].self, forKey: .brands) ?? []
    }
}

struct DatasetSource: Codable, Equatable, Sendable {
    let name: String
    let url: String
    let termsURL: String?
    let privacyURL: String?
    let note: String?

    static let empty = DatasetSource(
        name: "boykot.co",
        url: "https://www.boykot.co",
        termsURL: nil,
        privacyURL: nil,
        note: nil
    )

    private enum CodingKeys: String, CodingKey {
        case name, url, termsURL, privacyURL, note
    }

    init(name: String, url: String, termsURL: String?, privacyURL: String?, note: String?) {
        self.name = name
        self.url = url
        self.termsURL = termsURL
        self.privacyURL = privacyURL
        self.note = note
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? "boykot.co"
        url = try container.decodeIfPresent(String.self, forKey: .url) ?? "https://www.boykot.co"
        termsURL = try container.decodeIfPresent(String.self, forKey: .termsURL)
        privacyURL = try container.decodeIfPresent(String.self, forKey: .privacyURL)
        note = try container.decodeIfPresent(String.self, forKey: .note)
    }
}

struct BoycottCategory: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let name: String
    let sourceURL: String?
    let brandCount: Int

    init(id: String, name: String, sourceURL: String?, brandCount: Int) {
        self.id = id
        self.name = name
        self.sourceURL = sourceURL
        self.brandCount = brandCount
    }

    var sourceLink: URL? {
        guard let sourceURL,
              let url = URL(string: sourceURL),
              let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http" else {
            return nil
        }
        return url
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, sourceURL, brandCount
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? ""
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? "Diğer"
        sourceURL = try container.decodeIfPresent(String.self, forKey: .sourceURL)
        brandCount = try container.decodeIfPresent(Int.self, forKey: .brandCount) ?? 0
    }
}

struct Brand: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let name: String
    let primaryCategoryID: String
    let categoryIDs: [String]
    let description: String
    let status: String
    let sourceURL: String?
    let categoryNames: [String]

    init(
        id: String,
        name: String,
        primaryCategoryID: String,
        categoryIDs: [String],
        description: String,
        status: String,
        sourceURL: String?,
        categoryNames: [String]
    ) {
        self.id = id
        self.name = name
        self.primaryCategoryID = primaryCategoryID
        self.categoryIDs = categoryIDs
        self.description = description
        self.status = status
        self.sourceURL = sourceURL
        self.categoryNames = categoryNames
    }

    var isBoycott: Bool {
        let trimmed = status.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return true }
        let value = trimmed.lowercased(with: Locale(identifier: "tr_TR"))
        return value.contains("boykot") || value.contains("boycott")
    }

    var statusLabel: String {
        isBoycott ? "Boykot" : (status.isEmpty ? "Listede" : status.capitalized(with: Locale(identifier: "tr_TR")))
    }

    var initial: String {
        guard let first = name.trimmingCharacters(in: .whitespacesAndNewlines).first else {
            return "?"
        }
        return String(first).uppercased(with: Locale(identifier: "tr_TR"))
    }

    var sourceLink: URL? {
        let raw: String
        if let sourceURL, !sourceURL.isEmpty {
            raw = sourceURL
        } else {
            raw = "https://www.boykot.co/d/\(id)"
        }
        guard let url = URL(string: raw),
              let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http" else {
            return nil
        }
        return url
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, primaryCategoryID, categoryIDs, description, status, sourceURL, categoryNames
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? ""
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        categoryIDs = try container.decodeIfPresent([String].self, forKey: .categoryIDs) ?? []
        primaryCategoryID = try container.decodeIfPresent(String.self, forKey: .primaryCategoryID)
            ?? categoryIDs.first
            ?? ""
        description = try container.decodeIfPresent(String.self, forKey: .description) ?? ""
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? "boycott"
        sourceURL = try container.decodeIfPresent(String.self, forKey: .sourceURL)
        categoryNames = try container.decodeIfPresent([String].self, forKey: .categoryNames) ?? []
    }
}
