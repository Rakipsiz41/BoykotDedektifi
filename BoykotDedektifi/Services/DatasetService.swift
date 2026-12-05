import Foundation

struct DatasetFetchResult: Sendable {
    enum Outcome: Sendable {
        case updated(BoycottDataset, Data)
        case notModified
    }

    let outcome: Outcome
    let etag: String?
    let checkedAt: Date
    let byteCount: Int
}

final class DatasetService {
    private let session: URLSession

    init(session: URLSession? = nil) {
        if let session {
            self.session = session
        } else {
            let configuration = URLSessionConfiguration.default
            configuration.timeoutIntervalForRequest = 30
            configuration.timeoutIntervalForResource = 60
            configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
            configuration.waitsForConnectivity = false
            self.session = URLSession(configuration: configuration)
        }
    }

    func fetch(from url: URL, etag: String?) async throws -> DatasetFetchResult {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 30
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        request.setValue("BoykotDedektifi/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
        if let etag, !etag.isEmpty {
            request.setValue(etag, forHTTPHeaderField: "If-None-Match")
        }

        let result: (Data, URLResponse)
        do {
            result = try await session.data(for: request)
        } catch let error as URLError {
            throw DatasetError.from(error)
        } catch {
            throw DatasetError.transport(error.localizedDescription)
        }

        let data = result.0
        let response = result.1

        guard let http = response as? HTTPURLResponse else {
            throw DatasetError.invalidResponse
        }

        let responseETag = http.value(forHTTPHeaderField: "ETag")

        if http.statusCode == 304 {
            return DatasetFetchResult(
                outcome: .notModified,
                etag: responseETag ?? etag,
                checkedAt: Date(),
                byteCount: 0
            )
        }

        guard (200..<300).contains(http.statusCode) else {
            throw DatasetError.httpStatus(http.statusCode)
        }

        if let length = http.value(forHTTPHeaderField: "Content-Length"),
           let bytes = Int64(length),
           bytes > Int64(AppConfig.maximumResponseBytes) {
            throw DatasetError.responseTooLarge
        }

        guard data.count <= AppConfig.maximumResponseBytes else {
            throw DatasetError.responseTooLarge
        }

        let dataset: BoycottDataset
        do {
            dataset = try JSONDecoder().decode(BoycottDataset.self, from: data)
        } catch {
            throw DatasetError.decoding(error.localizedDescription)
        }

        try dataset.validate()

        return DatasetFetchResult(
            outcome: .updated(dataset, data),
            etag: responseETag,
            checkedAt: Date(),
            byteCount: data.count
        )
    }
}
