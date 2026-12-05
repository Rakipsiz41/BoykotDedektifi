import Foundation

enum ISO8601DateParser {
    private static let fractional: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let standard: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    static func date(from string: String) -> Date? {
        guard !string.isEmpty else { return nil }
        return fractional.date(from: string) ?? standard.date(from: string)
    }
}

enum DateText {
    private static let mediumFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    private static let shortFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.unitsStyle = .full
        return formatter
    }()

    static func medium(_ date: Date?) -> String {
        guard let date else { return "Bilinmiyor" }
        return mediumFormatter.string(from: date)
    }

    static func short(_ date: Date?) -> String {
        guard let date else { return "Bilinmiyor" }
        return shortFormatter.string(from: date)
    }

    static func relative(_ date: Date?) -> String {
        guard let date else { return "Hiç" }
        return relativeFormatter.localizedString(for: date, relativeTo: Date())
    }
}
