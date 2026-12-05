import Combine
import Foundation

enum RefreshTrigger: String {
    case initial
    case foreground
    case wifi
    case manual
    case background
    case pullToRefresh
}

@MainActor
final class DatasetStore: ObservableObject {
    @Published private(set) var dataset: BoycottDataset
    @Published private(set) var index: BrandIndex
    @Published private(set) var isRefreshing = false
    @Published private(set) var lastError: DatasetError?
    @Published private(set) var lastChecked: Date?
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var isUsingBundledData: Bool
    @Published private(set) var dataSizeBytes: Int

    private let settings: SettingsStore
    private let service: DatasetService
    private var metadata: CacheMetadata

    init(settings: SettingsStore, service: DatasetService = DatasetService()) {
        self.settings = settings
        self.service = service

        let loaded = DatasetCache.load()
        self.dataset = loaded.dataset
        self.index = BrandIndex(dataset: loaded.dataset)
        self.metadata = loaded.metadata
        self.isUsingBundledData = loaded.isBundled
        self.dataSizeBytes = loaded.byteCount
        self.lastChecked = loaded.metadata.lastChecked
        self.lastUpdated = loaded.metadata.lastUpdated ?? loaded.dataset.generatedDate
        if loaded.dataset.brands.isEmpty {
            self.lastError = .invalidPayload("Yerleşik boykot listesi yüklenemedi.")
        }
    }

    var errorMessage: String? {
        lastError?.localizedDescription
    }

    var brandCount: Int {
        index.totalBrandCount
    }

    var categoryCount: Int {
        index.categories.count
    }

    var categories: [BoycottCategory] {
        index.categories
    }

    var dataSizeText: String {
        guard dataSizeBytes > 0 else { return "Bilinmiyor" }
        return ByteCountFormatter.string(fromByteCount: Int64(dataSizeBytes), countStyle: .file)
    }

    var lastUpdatedText: String {
        DateText.medium(lastUpdated)
    }

    var lastCheckedText: String {
        DateText.medium(lastChecked)
    }

    var sourceText: String {
        isUsingBundledData ? "Yerleşik liste" : "İndirilen liste"
    }

    func categoryNames(for brand: Brand) -> [String] {
        index.categoryNames(for: brand)
    }

    func brands(in categoryID: String) -> [Brand] {
        index.brands(in: categoryID)
    }

    func brandCount(in categoryID: String) -> Int {
        index.brandCount(in: categoryID)
    }

    func search(query: String, categoryID: String?) -> [Brand] {
        index.search(query: query, categoryID: categoryID)
    }

    /// Matches an Open Food Facts product to brands in the boycott list.
    func matchedBrands(for product: BarcodeProduct) -> [Brand] {
        BarcodeMatcher.matches(
            brandNames: product.brandNames,
            productName: product.productName,
            brands: index.entries.map(\.brand)
        )
    }

    func shouldAutoRefresh(now: Date = Date(), isWiFi: Bool) -> Bool {
        UpdatePolicy.shouldAutoRefresh(
            settings: settings.settings,
            lastChecked: lastChecked,
            now: now,
            isWiFi: isWiFi
        )
    }

    @discardableResult
    func refresh(trigger: RefreshTrigger) async -> Bool {
        guard !isRefreshing else { return false }
        guard !Task.isCancelled else { return false }

        guard let url = settings.effectiveDataURL else {
            lastError = settings.dataURLValidationMessage == nil ? .missingDataURL : .invalidDataURL
            return false
        }

        isRefreshing = true
        lastError = nil
        defer { isRefreshing = false }

        #if DEBUG
        print("[DatasetStore] refresh: \(trigger.rawValue)")
        #endif

        let conditionalETag = isUsingBundledData ? nil : metadata.etag

        do {
            let result = try await service.fetch(from: url, etag: conditionalETag)
            switch result.outcome {
            case .notModified:
                metadata.lastChecked = result.checkedAt
                if let newETag = result.etag {
                    metadata.etag = newETag
                }
                metadata.source = .downloaded
                lastChecked = result.checkedAt
                isUsingBundledData = false
                persistMetadata()
                return true

            case .updated(let newDataset, let data):
                let incomingBrandCount = newDataset.validBrands.count
                if brandCount >= AppConfig.minimumValidBrandCount,
                   incomingBrandCount < Int(Double(brandCount) * AppConfig.minimumRetainedBrandRatio) {
                    lastError = .invalidPayload(
                        "İndirilen liste beklenenden küçük (\(incomingBrandCount) marka). Mevcut liste korundu."
                    )
                    return false
                }

                let newIndex = BrandIndex(dataset: newDataset)
                dataset = newDataset
                index = newIndex
                metadata = CacheMetadata(
                    lastChecked: result.checkedAt,
                    lastUpdated: newDataset.generatedDate ?? result.checkedAt,
                    etag: result.etag,
                    contentHash: newDataset.contentHash,
                    byteCount: data.count,
                    source: .downloaded
                )
                lastChecked = result.checkedAt
                lastUpdated = metadata.lastUpdated
                dataSizeBytes = data.count
                isUsingBundledData = false
                lastError = nil
                do {
                    try DatasetCache.save(data: data, metadata: metadata)
                } catch {
                    #if DEBUG
                    print("[DatasetStore] cache save failed: \(error)")
                    #endif
                }
                return true
            }
        } catch let error as DatasetError {
            if error == .cancelled { return false }
            lastError = error
            return false
        } catch is CancellationError {
            return false
        } catch {
            lastError = .transport(error.localizedDescription)
            return false
        }
    }

    func resetToBundledData() {
        DatasetCache.clear()
        guard let loaded = DatasetCache.loadBundledSeed() else {
            dataset = .empty
            index = BrandIndex(dataset: .empty)
            metadata = .empty
            lastChecked = nil
            lastUpdated = nil
            dataSizeBytes = 0
            isUsingBundledData = true
            lastError = .invalidPayload("Yerleşik boykot listesi yüklenemedi.")
            return
        }
        dataset = loaded.dataset
        index = BrandIndex(dataset: loaded.dataset)
        metadata = loaded.metadata
        lastChecked = nil
        lastUpdated = loaded.metadata.lastUpdated ?? loaded.dataset.generatedDate
        dataSizeBytes = loaded.byteCount
        isUsingBundledData = true
        lastError = nil
    }

    private func persistMetadata() {
        do {
            try DatasetCache.saveMetadata(metadata)
        } catch {
            #if DEBUG
            print("[DatasetStore] metadata save failed: \(error)")
            #endif
        }
    }
}
