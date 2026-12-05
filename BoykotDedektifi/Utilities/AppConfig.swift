import Foundation

enum AppConfig {
    static let appName = "Boykot Dedektifi"
    static let supportedSchemaVersion = 1
    static let minimumValidBrandCount = 100
    static let minimumRetainedBrandRatio = 0.5
    static let maximumResponseBytes = 15 * 1024 * 1024
    static let minimumWiFiRefreshInterval: TimeInterval = 60
    static let sourceSiteURL = URL(string: "https://www.boykot.co")!
    static let sourceTermsURL = URL(string: "https://www.boykot.co/terms")!
    static let sourcePrivacyURL = URL(string: "https://www.boykot.co/privacy")!
    static let openFoodFactsURL = URL(string: "https://world.openfoodfacts.org")!
    static let userAgent = "BoykotDedektifi/1.0 (iOS)"

    static let backgroundTaskIdentifier: String = {
        let bundleID = Bundle.main.bundleIdentifier ?? "com.boykot.dedektifi"
        return bundleID + ".refresh"
    }()

    /// Accepts production HTTPS URLs and HTTP localhost URLs for development.
    static func validatedDataURL(_ raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              !trimmed.contains("$("),
              !trimmed.contains("OWNER"),
              !trimmed.contains("REPO"),
              let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              let host = url.host?.lowercased() else {
            return nil
        }
        switch scheme {
        case "https":
            return url
        case "http":
            return (host == "localhost" || host == "127.0.0.1" || host == "::1") ? url : nil
        default:
            return nil
        }
    }

    /// The URL compiled into the app by CI (or set manually in project.yml).
    /// Placeholder values are treated as missing so the user can paste a real
    /// URL in Settings instead.
    static let defaultDataURLString: String? = {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "BoykotDataURL") as? String,
              let url = validatedDataURL(raw) else {
            return nil
        }
        return url.absoluteString
    }()

    static var defaultDataURL: URL? {
        guard let value = defaultDataURLString else { return nil }
        return URL(string: value)
    }

    static var versionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }
}
