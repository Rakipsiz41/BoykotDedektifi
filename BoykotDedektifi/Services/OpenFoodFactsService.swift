import Foundation

struct BarcodeProduct: Sendable {
    let barcode: String
    let productName: String
    let brandNames: [String]
}

enum BarcodeLookupError: LocalizedError {
    case invalidBarcode
    case notFound
    case server(Int)
    case invalidResponse
    case offline
    case network(String)

    var errorDescription: String? {
        switch self {
        case .invalidBarcode:
            return "Barkod 8–14 haneli bir sayı olmalı."
        case .notFound:
            return "Bu barkod Open Food Facts veritabanında bulunamadı."
        case .server(let code):
            return "Ürün servisi \(code) koduyla yanıt verdi."
        case .invalidResponse:
            return "Ürün servisinden geçerli bir yanıt alınamadı."
        case .offline:
            return "Ürün sorgusu için internet bağlantısı gerekiyor."
        case .network(let message):
            return "Ürün sorgusu başarısız: \(message)"
        }
    }
}

final class OpenFoodFactsService {
    func lookup(barcode: String) async throws -> BarcodeProduct {
        let cleaned = barcode.filter(\.isNumber)
        guard cleaned.count >= 8, cleaned.count <= 14 else {
            throw BarcodeLookupError.invalidBarcode
        }
        let endpoint = "https://world.openfoodfacts.org/api/v2/product/\(cleaned).json"
        guard var components = URLComponents(string: endpoint) else {
            throw BarcodeLookupError.invalidResponse
        }
        components.queryItems = [
            URLQueryItem(name: "fields", value: "product_name,product_name_tr,brands")
        ]
        guard let url = components.url else {
            throw BarcodeLookupError.invalidResponse
        }

        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(AppConfig.userAgent, forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 20

        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 30
        let session = URLSession(configuration: configuration)
        defer { session.finishTasksAndInvalidate() }

        let data: Data
        let response: URLResponse
        do {
            let result = try await session.data(for: request)
            data = result.0
            response = result.1
        } catch let error as URLError {
            if error.code == .notConnectedToInternet || error.code == .dataNotAllowed {
                throw BarcodeLookupError.offline
            }
            throw BarcodeLookupError.network(error.localizedDescription)
        } catch {
            throw BarcodeLookupError.network(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw BarcodeLookupError.invalidResponse
        }
        if http.statusCode == 404 {
            throw BarcodeLookupError.notFound
        }
        guard http.statusCode == 200 else {
            throw BarcodeLookupError.server(http.statusCode)
        }

        let decoded: OpenFoodFactsResponse
        do {
            decoded = try JSONDecoder().decode(OpenFoodFactsResponse.self, from: data)
        } catch {
            throw BarcodeLookupError.invalidResponse
        }
        guard decoded.status == 1, let product = decoded.product else {
            throw BarcodeLookupError.notFound
        }

        let turkishName = clean(product.productNameTr)
        let englishName = clean(product.productName)
        let productName = turkishName.isEmpty ? englishName : turkishName
        let brands = clean(product.brands)
            .components(separatedBy: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        return BarcodeProduct(
            barcode: cleaned,
            productName: productName.isEmpty ? "Bilinmeyen ürün" : productName,
            brandNames: brands
        )
    }

    private func clean(_ value: String?) -> String {
        (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private struct OpenFoodFactsResponse: Decodable {
    let status: Int?
    let product: OpenFoodFactsProduct?
}

private struct OpenFoodFactsProduct: Decodable {
    let productName: String?
    let productNameTr: String?
    let brands: String?

    enum CodingKeys: String, CodingKey {
        case productName = "product_name"
        case productNameTr = "product_name_tr"
        case brands
    }
}
