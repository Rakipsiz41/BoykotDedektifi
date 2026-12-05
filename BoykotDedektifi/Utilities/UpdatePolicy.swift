import Foundation

enum UpdatePolicy {
    static func shouldAutoRefresh(
        settings: AppSettings,
        lastChecked: Date?,
        now: Date = Date(),
        isWiFi: Bool
    ) -> Bool {
        guard settings.autoUpdateEnabled else { return false }
        guard let interval = settings.updateInterval.seconds else { return false }
        if settings.wifiOnly && !isWiFi { return false }
        guard let lastChecked else { return true }
        return now.timeIntervalSince(lastChecked) >= interval
    }
}
