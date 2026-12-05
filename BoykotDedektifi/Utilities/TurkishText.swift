import Foundation

enum TurkishText {
    static let locale = Locale(identifier: "tr_TR")

    private static let replacements: [Character: String] = [
        "ı": "i", "ş": "s", "ğ": "g", "ü": "u", "ö": "o", "ç": "c",
        "â": "a", "î": "i", "û": "u", "ê": "e", "ô": "o"
    ]

    /// Lowercases with Turkish rules, strips Turkish diacritics, and keeps
    /// only letters/digits so "Coca-Cola", "coca cola" and "cocacola" can
    /// all be found with the same query.
    static func normalized(_ input: String) -> String {
        let lowered = input.lowercased(with: locale)
        let mapped = lowered.map { replacements[$0] ?? String($0) }.joined()
        let folded = mapped.folding(
            options: [.diacriticInsensitive, .widthInsensitive],
            locale: Locale(identifier: "en_US_POSIX")
        )
        let cleaned = folded.replacingOccurrences(
            of: "[^a-z0-9]+",
            with: " ",
            options: .regularExpression
        )
        return cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func compact(_ input: String) -> String {
        normalized(input).replacingOccurrences(of: " ", with: "")
    }

    static func tokens(_ input: String) -> [String] {
        normalized(input)
            .split(separator: " ")
            .map(String.init)
            .filter { !$0.isEmpty }
    }
}
