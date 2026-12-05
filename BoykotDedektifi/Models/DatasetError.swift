import Foundation

enum DatasetError: LocalizedError, Equatable {
    case missingDataURL
    case invalidDataURL
    case offline
    case timedOut
    case cancelled
    case httpStatus(Int)
    case invalidResponse
    case responseTooLarge
    case decoding(String)
    case unsupportedSchema(Int)
    case invalidPayload(String)
    case transport(String)

    var errorDescription: String? {
        switch self {
        case .missingDataURL:
            return "Veri adresi tanımlı değil."
        case .invalidDataURL:
            return "Veri adresi geçerli değil."
        case .offline:
            return "İnternet bağlantısı yok."
        case .timedOut:
            return "Bağlantı zaman aşımına uğradı."
        case .cancelled:
            return "İstek iptal edildi."
        case .httpStatus(let code):
            return "Sunucu hatası (\(code))."
        case .invalidResponse:
            return "Sunucudan geçersiz yanıt geldi."
        case .responseTooLarge:
            return "İndirilecek veri beklenenden çok büyük."
        case .decoding:
            return "İndirilen veri okunamadı."
        case .unsupportedSchema(let version):
            return "Veri şeması bu uygulama sürümüyle uyumlu değil (sürüm \(version))."
        case .invalidPayload(let message):
            return message
        case .transport(let message):
            return message
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .missingDataURL, .invalidDataURL:
            return "Ayarlar > Gelişmiş bölümünden geçerli bir https adresi girin."
        case .offline:
            return "İnternet bağlantınızı kontrol edip tekrar deneyin. Yerleşik liste kullanılmaya devam eder."
        case .timedOut, .transport:
            return "Daha sonra tekrar deneyin."
        case .httpStatus:
            return "Sunucu geçici olarak yanıt vermiyor olabilir. Daha sonra tekrar deneyin."
        case .invalidResponse, .decoding, .invalidPayload:
            return "Veri adresini kontrol edin veya daha sonra tekrar deneyin."
        case .responseTooLarge:
            return "Veri adresinin doğru JSON dosyasını gösterdiğinden emin olun."
        case .unsupportedSchema:
            return "Uygulamanın yeni bir sürümünü yükleyin."
        case .cancelled:
            return nil
        }
    }

    static func from(_ error: URLError) -> DatasetError {
        switch error.code {
        case .cancelled:
            return .cancelled
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff:
            return .offline
        case .timedOut:
            return .timedOut
        case .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed, .secureConnectionFailed:
            return .transport("Sunucuya ulaşılamadı.")
        default:
            return .transport(error.localizedDescription)
        }
    }
}
