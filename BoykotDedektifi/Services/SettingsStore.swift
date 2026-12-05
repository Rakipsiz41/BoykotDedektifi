import Combine
import Foundation

@MainActor
final class SettingsStore: ObservableObject {
    @Published var settings: AppSettings {
        didSet { persist() }
    }

    private let defaults: UserDefaults
    private let storageKey = "boykot.settings.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) {
            self.settings = decoded
        } else {
            self.settings = .defaults
        }
    }

    var effectiveDataURL: URL? {
        let override = settings.dataURLOverride?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if override.isEmpty {
            return AppConfig.defaultDataURL
        }
        return AppConfig.validatedDataURL(override)
    }

    var effectiveDataURLString: String {
        let override = settings.dataURLOverride?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !override.isEmpty { return override }
        return AppConfig.defaultDataURLString ?? ""
    }

    var dataURLValidationMessage: String? {
        let override = settings.dataURLOverride?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !override.isEmpty else { return nil }
        guard AppConfig.validatedDataURL(override) != nil else {
            return "Geçerli bir https adresi girin."
        }
        return nil
    }

    func resetDataURLOverride() {
        settings.dataURLOverride = nil
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        defaults.set(data, forKey: storageKey)
    }
}
