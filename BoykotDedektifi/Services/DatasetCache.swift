import Foundation

enum CacheSource: String, Codable, Sendable {
    case bundled
    case downloaded
}

struct CacheMetadata: Codable, Equatable, Sendable {
    var lastChecked: Date?
    var lastUpdated: Date?
    var etag: String?
    var contentHash: String?
    var byteCount: Int
    var source: CacheSource

    static let empty = CacheMetadata(
        lastChecked: nil,
        lastUpdated: nil,
        etag: nil,
        contentHash: nil,
        byteCount: 0,
        source: .bundled
    )

    private enum CodingKeys: String, CodingKey {
        case lastChecked, lastUpdated, etag, contentHash, byteCount, source
    }

    init(
        lastChecked: Date?,
        lastUpdated: Date?,
        etag: String?,
        contentHash: String?,
        byteCount: Int,
        source: CacheSource
    ) {
        self.lastChecked = lastChecked
        self.lastUpdated = lastUpdated
        self.etag = etag
        self.contentHash = contentHash
        self.byteCount = byteCount
        self.source = source
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        lastChecked = try container.decodeIfPresent(Date.self, forKey: .lastChecked)
        lastUpdated = try container.decodeIfPresent(Date.self, forKey: .lastUpdated)
        etag = try container.decodeIfPresent(String.self, forKey: .etag)
        contentHash = try container.decodeIfPresent(String.self, forKey: .contentHash)
        byteCount = try container.decodeIfPresent(Int.self, forKey: .byteCount) ?? 0
        source = try container.decodeIfPresent(CacheSource.self, forKey: .source) ?? .bundled
    }
}

struct LoadedDataset: Sendable {
    let dataset: BoycottDataset
    let metadata: CacheMetadata
    let isBundled: Bool
    let byteCount: Int
}

enum DatasetCache {
    private static let cacheFileName = "brands.json"
    private static let metadataFileName = "metadata.json"
    private static let directoryName = "BoykotDedektifi"

    static func load() -> LoadedDataset {
        if let cached = loadCached() { return cached }
        if let bundled = loadBundledSeed() { return bundled }
        return LoadedDataset(dataset: .empty, metadata: .empty, isBundled: true, byteCount: 0)
    }

    static func loadBundledSeed() -> LoadedDataset? {
        guard let url = Bundle.main.url(forResource: "brands", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        do {
            let dataset = try JSONDecoder().decode(BoycottDataset.self, from: data)
            try dataset.validate()
            let metadata = CacheMetadata(
                lastChecked: nil,
                lastUpdated: dataset.generatedDate,
                etag: nil,
                contentHash: dataset.contentHash,
                byteCount: data.count,
                source: .bundled
            )
            return LoadedDataset(dataset: dataset, metadata: metadata, isBundled: true, byteCount: data.count)
        } catch {
            return nil
        }
    }

    static func save(data: Data, metadata: CacheMetadata) throws {
        let directory = try ensureDirectory()
        try data.write(to: directory.appendingPathComponent(cacheFileName), options: .atomic)
        try writeMetadata(metadata, to: directory)
        excludeFromBackup(directory)
    }

    static func saveMetadata(_ metadata: CacheMetadata) throws {
        let directory = try ensureDirectory()
        try writeMetadata(metadata, to: directory)
        excludeFromBackup(directory)
    }

    static func clear() {
        guard let directory = try? ensureDirectory() else { return }
        try? FileManager.default.removeItem(at: directory.appendingPathComponent(cacheFileName))
        try? FileManager.default.removeItem(at: directory.appendingPathComponent(metadataFileName))
    }

    private static func loadCached() -> LoadedDataset? {
        guard let directory = try? ensureDirectory() else { return nil }
        let fileURL = directory.appendingPathComponent(cacheFileName)
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        do {
            let dataset = try JSONDecoder().decode(BoycottDataset.self, from: data)
            try dataset.validate()
            let metadata = loadMetadata(from: directory) ?? CacheMetadata(
                lastChecked: nil,
                lastUpdated: dataset.generatedDate,
                etag: nil,
                contentHash: dataset.contentHash,
                byteCount: data.count,
                source: .downloaded
            )
            return LoadedDataset(
                dataset: dataset,
                metadata: metadata,
                isBundled: false,
                byteCount: data.count
            )
        } catch {
            return nil
        }
    }

    private static func loadMetadata(from directory: URL) -> CacheMetadata? {
        let url = directory.appendingPathComponent(metadataFileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(CacheMetadata.self, from: data)
    }

    private static func writeMetadata(_ metadata: CacheMetadata, to directory: URL) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(metadata)
        try data.write(to: directory.appendingPathComponent(metadataFileName), options: .atomic)
    }

    private static func ensureDirectory() throws -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let directory = base.appendingPathComponent(directoryName, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private static func excludeFromBackup(_ url: URL) {
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var mutableURL = url
        try? mutableURL.setResourceValues(values)
    }
}
