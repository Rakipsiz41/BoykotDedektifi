import Foundation

struct BrandIndex: Sendable {
    struct Entry: Sendable {
        let brand: Brand
        let nameNormalized: String
        let nameCompact: String
        let allNormalized: String
        let allCompact: String
    }

    let entries: [Entry]
    let categories: [BoycottCategory]
    let categoryNameByID: [String: String]
    let brandCountsByCategory: [String: Int]
    let brandsByCategoryID: [String: [Entry]]
    let totalBrandCount: Int

    init(dataset: BoycottDataset) {
        var categoryMap: [String: String] = [:]
        for category in dataset.categories where !category.id.isEmpty {
            categoryMap[category.id] = category.name
        }

        let sortedBrands = dataset.validBrands.sorted {
            let result = $0.name.localizedStandardCompare($1.name)
            if result != .orderedSame { return result == .orderedAscending }
            return $0.id < $1.id
        }

        var builtEntries: [Entry] = []
        builtEntries.reserveCapacity(sortedBrands.count)
        var counts: [String: Int] = [:]
        var grouped: [String: [Entry]] = [:]

        for brand in sortedBrands {
            let categoryIDs = brand.categoryIDs.isEmpty
                ? (brand.primaryCategoryID.isEmpty ? [] : [brand.primaryCategoryID])
                : brand.categoryIDs

            let resolvedNames: [String]
            if !categoryIDs.isEmpty {
                let names = categoryIDs.compactMap { categoryMap[$0] }
                resolvedNames = names.isEmpty ? brand.categoryNames : names
            } else {
                resolvedNames = brand.categoryNames
            }

            let searchable = ([brand.name, brand.description] + resolvedNames)
                .joined(separator: " ")
            let entry = Entry(
                brand: brand,
                nameNormalized: TurkishText.normalized(brand.name),
                nameCompact: TurkishText.compact(brand.name),
                allNormalized: TurkishText.normalized(searchable),
                allCompact: TurkishText.compact(searchable)
            )
            builtEntries.append(entry)

            for categoryID in Set(categoryIDs) where !categoryID.isEmpty {
                counts[categoryID, default: 0] += 1
                grouped[categoryID, default: []].append(entry)
            }
        }

        entries = builtEntries
        categories = dataset.categories
        categoryNameByID = categoryMap
        brandCountsByCategory = counts
        brandsByCategoryID = grouped
        totalBrandCount = builtEntries.count
    }

    func categoryNames(for brand: Brand) -> [String] {
        let ids = brand.categoryIDs.isEmpty
            ? (brand.primaryCategoryID.isEmpty ? [] : [brand.primaryCategoryID])
            : brand.categoryIDs
        let names = ids.compactMap { categoryNameByID[$0] }
        return names.isEmpty ? brand.categoryNames : names
    }

    func brands(in categoryID: String) -> [Brand] {
        (brandsByCategoryID[categoryID] ?? []).map(\.brand)
    }

    func brandCount(in categoryID: String) -> Int {
        brandCountsByCategory[categoryID] ?? 0
    }

    func search(query: String, categoryID: String?) -> [Brand] {
        let normalizedQuery = TurkishText.normalized(query)
        let queryTokens = normalizedQuery
            .split(separator: " ")
            .map(String.init)
            .filter { !$0.isEmpty }
        let compactQuery = TurkishText.compact(query)

        let pool: [Entry]
        if let categoryID, !categoryID.isEmpty {
            // An unknown or empty category must return no results instead of
            // silently falling back to the full list.
            pool = brandsByCategoryID[categoryID] ?? []
        } else {
            pool = entries
        }

        guard !normalizedQuery.isEmpty else {
            return pool.map(\.brand)
        }

        var scored: [(entry: Entry, score: Int)] = []
        scored.reserveCapacity(pool.count)

        for entry in pool {
            let matchesAllTokens = queryTokens.allSatisfy { token in
                entry.allNormalized.contains(token) || entry.allCompact.contains(token)
            }
            guard matchesAllTokens else { continue }

            var score = 0
            if entry.nameNormalized == normalizedQuery {
                score += 100
            } else if entry.nameNormalized.hasPrefix(normalizedQuery) {
                score += 80
            } else if !compactQuery.isEmpty && entry.nameCompact.hasPrefix(compactQuery) {
                score += 70
            } else if entry.nameNormalized.contains(normalizedQuery) {
                score += 60
            } else if !compactQuery.isEmpty && entry.nameCompact.contains(compactQuery) {
                score += 50
            } else if entry.allNormalized.contains(normalizedQuery) {
                score += 30
            } else {
                score += 10
            }

            if !queryTokens.isEmpty && queryTokens.allSatisfy({ token in
                entry.nameNormalized.contains(token) || entry.nameCompact.contains(token)
            }) {
                score += 15
            }

            scored.append((entry, score))
        }

        scored.sort { lhs, rhs in
            if lhs.score != rhs.score { return lhs.score > rhs.score }
            let comparison = lhs.entry.brand.name.localizedStandardCompare(rhs.entry.brand.name)
            if comparison != .orderedSame { return comparison == .orderedAscending }
            return lhs.entry.brand.id < rhs.entry.brand.id
        }

        return scored.map { $0.entry.brand }
    }
}
