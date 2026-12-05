import Foundation

enum BarcodeMatcher {
    static func matches(brandNames: [String], productName: String, brands: [Brand]) -> [Brand] {
        var rawCandidates = brandNames.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        if rawCandidates.isEmpty, !productName.isEmpty {
            rawCandidates = [productName]
        }
        guard !rawCandidates.isEmpty else { return [] }

        let candidates = candidateTokenGroups(from: rawCandidates)
        guard !candidates.isEmpty else { return [] }

        var found: [String: Brand] = [:]
        for brand in brands {
            let brandTokens = TurkishText.tokens(brand.name)
            guard !brandTokens.isEmpty else { continue }
            if candidates.contains(where: { matches(brandTokens: brandTokens, candidateTokens: $0) }) {
                found[brand.id] = brand
            }
        }
        return found.values.sorted {
            let lhs = TurkishText.normalized($0.name)
            let rhs = TurkishText.normalized($1.name)
            if lhs != rhs { return lhs < rhs }
            return $0.id < $1.id
        }
    }

    private static func candidateTokenGroups(from values: [String]) -> [[String]] {
        let separators = CharacterSet(charactersIn: ",;/|")
        var groups: [[String]] = []
        for value in values {
            for part in value.components(separatedBy: separators) {
                let tokens = TurkishText.tokens(part)
                if !tokens.isEmpty {
                    groups.append(tokens)
                }
            }
        }
        return groups
    }

    private static func matches(brandTokens: [String], candidateTokens: [String]) -> Bool {
        if brandTokens.count == 1, let token = brandTokens.first {
            guard token.count >= 3 else { return false }
            if candidateTokens.contains(token) { return true }
            if token.count >= 5 {
                return candidateTokens.contains { candidate in
                    candidate.count >= 4 &&
                        (candidate.hasPrefix(token) || token.hasPrefix(candidate))
                }
            }
            return false
        }
        guard candidateTokens.count >= brandTokens.count else { return false }
        let upperBound = candidateTokens.count - brandTokens.count
        for start in 0...upperBound {
            if Array(candidateTokens[start..<(start + brandTokens.count)]) == brandTokens {
                return true
            }
        }

        return false
    }
}
