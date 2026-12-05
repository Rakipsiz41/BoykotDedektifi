import Foundation

enum UpdateInterval: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case daily
    case everyThreeDays
    case weekly
    case monthly
    case never

    var id: String { rawValue }

    var title: String {
        switch self {
        case .daily: return "Günlük"
        case .everyThreeDays: return "3 günde bir"
        case .weekly: return "Haftalık"
        case .monthly: return "Aylık"
        case .never: return "Asla"
        }
    }

    var detail: String {
        switch self {
        case .daily: return "Günde bir kez kontrol edilir."
        case .everyThreeDays: return "Üç günde bir kontrol edilir."
        case .weekly: return "Haftada bir kontrol edilir."
        case .monthly: return "Ayda bir kontrol edilir."
        case .never: return "Zamanlanmış kontrol yapılmaz."
        }
    }

    var seconds: TimeInterval? {
        switch self {
        case .daily: return 24 * 60 * 60
        case .everyThreeDays: return 3 * 24 * 60 * 60
        case .weekly: return 7 * 24 * 60 * 60
        case .monthly: return 30 * 24 * 60 * 60
        case .never: return nil
        }
    }
}

struct AppSettings: Codable, Equatable, Sendable {
    var autoUpdateEnabled: Bool
    var updateOnWiFi: Bool
    var wifiOnly: Bool
    var backgroundRefreshEnabled: Bool
    var updateInterval: UpdateInterval
    var dataURLOverride: String?

    init(
        autoUpdateEnabled: Bool = true,
        updateOnWiFi: Bool = true,
        wifiOnly: Bool = true,
        backgroundRefreshEnabled: Bool = true,
        updateInterval: UpdateInterval = .daily,
        dataURLOverride: String? = nil
    ) {
        self.autoUpdateEnabled = autoUpdateEnabled
        self.updateOnWiFi = updateOnWiFi
        self.wifiOnly = wifiOnly
        self.backgroundRefreshEnabled = backgroundRefreshEnabled
        self.updateInterval = updateInterval
        self.dataURLOverride = dataURLOverride
    }

    static let defaults = AppSettings()

    private enum CodingKeys: String, CodingKey {
        case autoUpdateEnabled, updateOnWiFi, wifiOnly, backgroundRefreshEnabled, updateInterval, dataURLOverride
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        autoUpdateEnabled = try container.decodeIfPresent(Bool.self, forKey: .autoUpdateEnabled) ?? true
        updateOnWiFi = try container.decodeIfPresent(Bool.self, forKey: .updateOnWiFi) ?? true
        wifiOnly = try container.decodeIfPresent(Bool.self, forKey: .wifiOnly) ?? true
        backgroundRefreshEnabled = try container.decodeIfPresent(Bool.self, forKey: .backgroundRefreshEnabled) ?? true
        updateInterval = try container.decodeIfPresent(UpdateInterval.self, forKey: .updateInterval) ?? .daily
        dataURLOverride = try container.decodeIfPresent(String.self, forKey: .dataURLOverride)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(autoUpdateEnabled, forKey: .autoUpdateEnabled)
        try container.encode(updateOnWiFi, forKey: .updateOnWiFi)
        try container.encode(wifiOnly, forKey: .wifiOnly)
        try container.encode(backgroundRefreshEnabled, forKey: .backgroundRefreshEnabled)
        try container.encode(updateInterval, forKey: .updateInterval)
        try container.encodeIfPresent(dataURLOverride, forKey: .dataURLOverride)
    }
}
