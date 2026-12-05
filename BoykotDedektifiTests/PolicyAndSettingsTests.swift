import XCTest
@testable import BoykotDedektifi

final class UpdatePolicyTests: XCTestCase {
    func testFirstLaunchRefreshes() {
        let settings = AppSettings()
        XCTAssertTrue(UpdatePolicy.shouldAutoRefresh(
            settings: settings,
            lastChecked: nil,
            isWiFi: true
        ))
    }

    func testDailyIntervalRespectsLastCheck() {
        var settings = AppSettings()
        settings.wifiOnly = false
        let now = Date(timeIntervalSince1970: 1_000_000)
        XCTAssertFalse(UpdatePolicy.shouldAutoRefresh(
            settings: settings,
            lastChecked: now.addingTimeInterval(-60 * 60),
            now: now,
            isWiFi: false
        ))
        XCTAssertTrue(UpdatePolicy.shouldAutoRefresh(
            settings: settings,
            lastChecked: now.addingTimeInterval(-25 * 60 * 60),
            now: now,
            isWiFi: false
        ))
    }

    func testWiFiOnlyBlocksCellular() {
        var settings = AppSettings()
        settings.wifiOnly = true
        XCTAssertFalse(UpdatePolicy.shouldAutoRefresh(
            settings: settings,
            lastChecked: nil,
            isWiFi: false
        ))
        XCTAssertTrue(UpdatePolicy.shouldAutoRefresh(
            settings: settings,
            lastChecked: nil,
            isWiFi: true
        ))
    }

    func testNeverIntervalAndDisabledAutoUpdate() {
        var settings = AppSettings()
        settings.updateInterval = .never
        XCTAssertFalse(UpdatePolicy.shouldAutoRefresh(
            settings: settings,
            lastChecked: nil,
            isWiFi: true
        ))

        settings.updateInterval = .daily
        settings.autoUpdateEnabled = false
        XCTAssertFalse(UpdatePolicy.shouldAutoRefresh(
            settings: settings,
            lastChecked: nil,
            isWiFi: true
        ))
    }

    func testIntervalDurations() {
        XCTAssertEqual(UpdateInterval.daily.seconds, 86_400)
        XCTAssertEqual(UpdateInterval.everyThreeDays.seconds, 259_200)
        XCTAssertEqual(UpdateInterval.weekly.seconds, 604_800)
        XCTAssertEqual(UpdateInterval.monthly.seconds, 2_592_000)
        XCTAssertNil(UpdateInterval.never.seconds)
    }
}

final class SettingsTests: XCTestCase {
    func testDefaults() {
        let settings = AppSettings()
        XCTAssertTrue(settings.autoUpdateEnabled)
        XCTAssertTrue(settings.updateOnWiFi)
        XCTAssertTrue(settings.wifiOnly)
        XCTAssertTrue(settings.backgroundRefreshEnabled)
        XCTAssertEqual(settings.updateInterval, .daily)
        XCTAssertNil(settings.dataURLOverride)
    }

    func testRoundTrip() throws {
        var settings = AppSettings()
        settings.autoUpdateEnabled = false
        settings.updateOnWiFi = false
        settings.wifiOnly = false
        settings.backgroundRefreshEnabled = false
        settings.updateInterval = .weekly
        settings.dataURLOverride = "https://example.com/brands.json"

        let data = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(AppSettings.self, from: data)
        XCTAssertEqual(decoded, settings)
    }

    func testMissingKeysUseDefaults() throws {
        let data = Data("{}".utf8)
        let decoded = try JSONDecoder().decode(AppSettings.self, from: data)
        XCTAssertEqual(decoded, AppSettings())
    }
}

final class TurkishTextTests: XCTestCase {
    func testNormalization() {
        XCTAssertEqual(TurkishText.normalized("İstanbul"), "istanbul")
        XCTAssertEqual(TurkishText.normalized("ÇĞİÖŞÜ"), "cgiosu")
        XCTAssertEqual(TurkishText.compact("Coca-Cola"), "cocacola")
        XCTAssertEqual(TurkishText.normalized("McDonald's"), "mcdonald s")
    }

    func testNormalizationHandlesWidthAndDiacritics() {
        XCTAssertEqual(TurkishText.normalized("Café"), "cafe")
        XCTAssertEqual(TurkishText.normalized("ＡＢＣ"), "abc")
        XCTAssertEqual(TurkishText.normalized("Iğdır"), "igdir")
    }

    func testTokensSplitPunctuationAndSymbols() {
        XCTAssertEqual(
            TurkishText.tokens("Coca-Cola & Ülker!"),
            ["coca", "cola", "ulker"]
        )
        XCTAssertEqual(TurkishText.tokens("  "), [])
    }
}
