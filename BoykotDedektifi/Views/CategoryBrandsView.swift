import SwiftUI

struct CategoryBrandsView: View {
    let category: BoycottCategory
    @EnvironmentObject private var store: DatasetStore

    private var brands: [Brand] {
        store.brands(in: category.id)
    }

    var body: some View {
        Group {
            if brands.isEmpty {
                EmptyStateView(
                    icon: CategoryIcon.symbol(for: category.id),
                    title: "Marka yok",
                    message: "Bu kategoride şu anda gösterilecek marka bulunmuyor."
                )
            } else {
                List {
                    Section {
                        ForEach(brands) { brand in
                            NavigationLink(destination: BrandDetailView(brand: brand)) {
                                BrandRow(
                                    brand: brand,
                                    categoryNames: store.categoryNames(for: brand)
                                )
                            }
                        }
                    } header: {
                        Text("\(brands.count) marka")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .textCase(nil)
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle(category.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
